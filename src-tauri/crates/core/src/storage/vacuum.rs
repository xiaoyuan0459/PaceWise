//! 迁移或大批量删除之后的 VACUUM：磁盘阈值、失败退避与后台 worker。
//!
//! VACUUM 会重写整个数据库文件，过程中需要差不多「当前库大小 + 重建副本」的
//! 临时空间。空间不够时**不尝试**，把标记留着；尝试失败按 1h / 6h / 24h
//! 指数退避（上限 7 天），不在打开数据库的线程上同步重试。

use std::path::{Path, PathBuf};
use std::time::Duration;

use super::estimate::disk_free_bytes;
use super::write_lock::{self, WriteLockError, WritePurpose};
use super::*;

pub(crate) const STORAGE_VACUUM_RETRY_AT_KEY: &str = "storage_vacuum_retry_at";
const STORAGE_VACUUM_ATTEMPTS_KEY: &str = "storage_vacuum_attempts";

/// 无论库多小，VACUUM 前至少要有这么多空闲空间。
const MIN_VACUUM_FREE_BYTES: u64 = 256 * 1024 * 1024;

/// 后台 worker 的轮询间隔和首次延迟（让启动时的迁移、压缩先跑完）。
const MAINTENANCE_INTERVAL: Duration = Duration::from_secs(60 * 60);
const MAINTENANCE_STARTUP_DELAY: Duration = Duration::from_secs(20);

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum StorageVacuumOutcome {
    Vacuumed {
        before_bytes: u64,
        after_bytes: u64,
    },
    NothingPending,
    WaitingForRetry {
        retry_at: DateTime<Utc>,
    },
    Busy,
    NotEnoughSpace {
        required: u64,
        free: u64,
    },
    Failed {
        message: String,
        retry_at: DateTime<Utc>,
    },
}

impl Database {
    pub fn storage_vacuum_pending(&self) -> Result<bool> {
        Ok(self.get_app_meta(STORAGE_VACUUM_PENDING_KEY)?.is_some())
    }

    pub fn storage_vacuum_retry_at(&self) -> Result<Option<DateTime<Utc>>> {
        self.get_app_meta(STORAGE_VACUUM_RETRY_AT_KEY)?
            .map(|text| parse_datetime(&text, STORAGE_VACUUM_RETRY_AT_KEY))
            .transpose()
    }

    pub(super) fn mark_storage_vacuum_pending(&self) -> Result<()> {
        self.set_app_meta(STORAGE_VACUUM_PENDING_KEY, "1")
    }

    pub(super) fn clear_storage_vacuum_pending(&self) -> Result<()> {
        self.conn.execute(
            "DELETE FROM app_meta WHERE key IN (?1, ?2, ?3)",
            params![
                STORAGE_VACUUM_PENDING_KEY,
                STORAGE_VACUUM_RETRY_AT_KEY,
                STORAGE_VACUUM_ATTEMPTS_KEY,
            ],
        )?;
        Ok(())
    }

    /// 记一次失败并把重试时间往后推。返回写进库里的那个时间。
    pub(super) fn note_storage_vacuum_failure(&self, now: DateTime<Utc>) -> Result<DateTime<Utc>> {
        let attempts: i64 = self
            .get_app_meta(STORAGE_VACUUM_ATTEMPTS_KEY)?
            .and_then(|value| value.parse().ok())
            .unwrap_or(0)
            + 1;
        self.set_app_meta(STORAGE_VACUUM_ATTEMPTS_KEY, &attempts.to_string())?;
        self.set_app_meta(STORAGE_VACUUM_PENDING_KEY, "1")?;
        let retry_at = now + vacuum_backoff(attempts);
        self.set_app_meta(STORAGE_VACUUM_RETRY_AT_KEY, &retry_at.to_rfc3339())?;
        Ok(retry_at)
    }

    /// VACUUM 需要的最小空闲空间：库文件 + WAL + 两者之外的重建余量。
    pub fn storage_vacuum_required_free(&self) -> Result<u64> {
        let (database_bytes, wal_bytes) = self.database_bytes()?;
        Ok(database_bytes
            .saturating_add(wal_bytes)
            .saturating_add((database_bytes / 4).max(MIN_VACUUM_FREE_BYTES)))
    }

    /// 库文件与 WAL 的字节数（内存库的库文件按页数估算）。
    fn database_bytes(&self) -> Result<(u64, u64)> {
        let page_count: i64 = self
            .conn
            .query_row("PRAGMA page_count", [], |row| row.get(0))
            .unwrap_or(0);
        let page_size: i64 = self
            .conn
            .query_row("PRAGMA page_size", [], |row| row.get(0))
            .unwrap_or(0);
        let database = (page_count.max(0) as u64).saturating_mul(page_size.max(0) as u64);
        let wal = self
            .data_dir()
            .map(|dir| {
                std::fs::metadata(dir.join("zepp.db-wal"))
                    .map(|meta| meta.len())
                    .unwrap_or(0)
            })
            .unwrap_or(0);
        Ok((database, wal))
    }

    /// 后台 worker / CLI 的公开入口。内存库没有可以加锁和 VACUUM 的文件。
    pub fn vacuum_storage(&self, force: bool) -> Result<StorageVacuumOutcome> {
        let Some(data_dir) = self.data_dir() else {
            return Err(ZeppBridgeError::ConfigError(
                "内存数据库没有需要整理的磁盘文件".into(),
            ));
        };
        let free = disk_free_bytes(&data_dir).unwrap_or(0);
        self.vacuum_storage_with(&data_dir, free, Utc::now(), force)
    }

    /// 可测试的一层：空间和当前时间由调用方给。
    pub(crate) fn vacuum_storage_with(
        &self,
        data_dir: &Path,
        free_bytes: u64,
        now: DateTime<Utc>,
        force: bool,
    ) -> Result<StorageVacuumOutcome> {
        // 手动触发（`force`）时不等标记、不等退避：用户现在就要做。
        let pending_at_start = self.storage_vacuum_pending()?;
        if !pending_at_start && !force {
            return Ok(StorageVacuumOutcome::NothingPending);
        }
        if !force {
            if let Some(retry_at) = self.storage_vacuum_retry_at()? {
                if retry_at > now {
                    return Ok(StorageVacuumOutcome::WaitingForRetry { retry_at });
                }
            }
        }
        // 重放和压缩自己就在写库；此刻插一个整库重写只会拖慢双方。
        if compaction_in_progress() || replay_in_progress() {
            return Ok(StorageVacuumOutcome::Busy);
        }
        let required = self.storage_vacuum_required_free()?;
        if free_bytes < required {
            return Ok(StorageVacuumOutcome::NotEnoughSpace {
                required,
                free: free_bytes,
            });
        }
        // 写锁挡住别的进程；同步租约挡住一次即将写库的同步。
        let _write = match write_lock::try_acquire(data_dir, WritePurpose::Vacuum) {
            Ok(guard) => guard,
            Err(WriteLockError::Busy { .. }) => return Ok(StorageVacuumOutcome::Busy),
            Err(WriteLockError::Unavailable(error)) => {
                return Err(ZeppBridgeError::ConfigError(format!(
                    "无法建立 VACUUM 写入锁：{error}"
                )))
            }
        };
        let _sync =
            match write_lock::acquire_sync_lease(data_dir, WritePurpose::Vacuum, Duration::ZERO) {
                Ok(guard) => guard,
                Err(WriteLockError::Busy { .. }) => return Ok(StorageVacuumOutcome::Busy),
                Err(WriteLockError::Unavailable(error)) => {
                    return Err(ZeppBridgeError::ConfigError(format!(
                        "无法建立 VACUUM 同步租约：{error}"
                    )))
                }
            };
        // 等锁的这段时间里，另一个进程可能已经做完并把标记清了。只对「因为
        // 有标记才进来的」那一次短路；手动触发的仍然照做。
        if pending_at_start && !self.storage_vacuum_pending()? {
            return Ok(StorageVacuumOutcome::NothingPending);
        }
        let (before_bytes, _) = self.database_bytes()?;
        match self.conn.execute_batch("VACUUM") {
            Ok(()) => {
                let (after_bytes, _) = self.database_bytes()?;
                self.clear_storage_vacuum_pending()?;
                Ok(StorageVacuumOutcome::Vacuumed {
                    before_bytes,
                    after_bytes,
                })
            }
            Err(error) => {
                let message = error.to_string();
                let retry_at = self.note_storage_vacuum_failure(now)?;
                tracing::warn!("VACUUM 失败，{retry_at} 之后重试：{error}");
                Ok(StorageVacuumOutcome::Failed { message, retry_at })
            }
        }
    }
}

/// 1h → 6h → 24h → 48h → …，上限 7 天。
fn vacuum_backoff(attempts: i64) -> Duration {
    const FIRST_HOURS: i64 = 1;
    const SECOND_HOURS: i64 = 6;
    const THIRD_HOURS: i64 = 24;
    const CAP_HOURS: i64 = 24 * 7;
    let hours = match attempts {
        ..=1 => FIRST_HOURS,
        2 => SECOND_HOURS,
        3 => THIRD_HOURS,
        _ => THIRD_HOURS
            .saturating_mul(1 << (attempts - 3).min(16))
            .min(CAP_HOURS),
    };
    Duration::from_secs(hours as u64 * 60 * 60)
}

/// 启动后台维护 worker：每轮检查标记、让路给同步/重放/压缩、空间不够就
/// 保留标记，失败按退避顺延。进程内只该调用一次。
pub fn spawn_storage_vacuum_worker(data_dir: impl Into<PathBuf>) {
    let data_dir = data_dir.into();
    let _ = std::thread::Builder::new()
        .name("zeppbridge-storage-vacuum".into())
        .spawn(move || {
            std::thread::sleep(MAINTENANCE_STARTUP_DELAY);
            loop {
                run_storage_vacuum_round(&data_dir);
                std::thread::sleep(MAINTENANCE_INTERVAL);
            }
        });
}

fn run_storage_vacuum_round(data_dir: &Path) {
    let db = match Database::open_without_migration(data_dir.join("zepp.db")) {
        Ok(db) => db,
        Err(error) => {
            tracing::warn!("后台维护无法打开数据库：{error}");
            return;
        }
    };
    match db.vacuum_storage(false) {
        Ok(StorageVacuumOutcome::Vacuumed {
            before_bytes,
            after_bytes,
        }) => tracing::info!("VACUUM 完成：{} → {} 字节", before_bytes, after_bytes),
        Ok(
            StorageVacuumOutcome::NothingPending
            | StorageVacuumOutcome::WaitingForRetry { .. }
            | StorageVacuumOutcome::Busy
            | StorageVacuumOutcome::NotEnoughSpace { .. },
        ) => {}
        Ok(StorageVacuumOutcome::Failed { message, .. }) => {
            tracing::warn!("后台 VACUUM 失败：{message}");
        }
        Err(error) => tracing::warn!("后台维护出错：{error}"),
    }
}
