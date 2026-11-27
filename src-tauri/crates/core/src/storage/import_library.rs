//! 把已有的 ZeppBridge 数据目录复制进 PaceWise 自己的数据目录。
//!
//! 只读源库、写副本；绝不共享目录（fork 的 schema 会继续往前迁移，源库还要留给
//! 上游 ZeppBridge）。导入在 `AppCore::open` 之前调用。

use std::path::{Path, PathBuf};
use std::time::Duration;

use rusqlite::{Connection, OpenFlags, OptionalExtension};
use serde::Serialize;

use crate::models::error::{Result, ZeppBridgeError};

use super::CURRENT_SCHEMA_VERSION;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryInfo {
    pub schema_version: i64,
    pub workouts: i64,
    pub owner: Option<String>,
    pub has_advanced_auth: bool,
    pub has_official_auth: bool,
    pub database_bytes: u64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ImportReport {
    pub schema_version: i64,
    pub workouts: i64,
    pub database_bytes: u64,
}

fn source_db(source: &Path) -> PathBuf {
    if source.is_dir() {
        source.join("zepp.db")
    } else {
        source.to_path_buf()
    }
}

fn source_dir(source: &Path) -> PathBuf {
    if source.is_dir() {
        source.to_path_buf()
    } else {
        source
            .parent()
            .map(Path::to_path_buf)
            .unwrap_or_else(|| PathBuf::from("."))
    }
}

/// 看一份待导入库的概况；不改任何文件。
pub fn inspect_library(source: &Path) -> Result<LibraryInfo> {
    let db_path = source_db(source);
    if !db_path.is_file() {
        return Err(ZeppBridgeError::ConfigError(format!(
            "找不到数据库：{}",
            db_path.display()
        )));
    }
    let dir = source_dir(source);
    let conn = Connection::open_with_flags(
        &db_path,
        OpenFlags::SQLITE_OPEN_READ_ONLY | OpenFlags::SQLITE_OPEN_NO_MUTEX,
    )?;
    let schema_version: i64 = conn.query_row("PRAGMA user_version", [], |row| row.get(0))?;
    let workouts: i64 = conn
        .query_row("SELECT COUNT(*) FROM workouts", [], |row| row.get(0))
        .unwrap_or(0);
    let owner: Option<String> = conn
        .query_row(
            "SELECT value FROM app_meta WHERE key = 'library_owner_user_id'",
            [],
            |row| row.get(0),
        )
        .optional()
        .unwrap_or(None);
    let database_bytes = std::fs::metadata(&db_path)
        .map(|meta| meta.len())
        .unwrap_or(0);
    Ok(LibraryInfo {
        schema_version,
        workouts,
        owner,
        has_advanced_auth: dir.join("auth.json").is_file(),
        has_official_auth: dir.join("official.json").is_file(),
        database_bytes,
    })
}

/// 复制源库到 `target_dir/zepp.db`，并带上不敏感的凭据元数据。
///
/// 源目录保持只读；目标库里已有的旧文件会被改名保留，导入失败时不会丢掉原库。
pub fn import_library(source: &Path, target_dir: &Path) -> Result<ImportReport> {
    let info = inspect_library(source)?;
    if info.schema_version > CURRENT_SCHEMA_VERSION {
        return Err(ZeppBridgeError::DataUnavailable(format!(
            "源库 schema v{} 比当前支持的 v{CURRENT_SCHEMA_VERSION} 新；请先升级 PaceWise",
            info.schema_version
        )));
    }
    std::fs::create_dir_all(target_dir)?;
    let source_db_path = source_db(source);
    let source_dir_path = source_dir(source);
    let staging = target_dir.join("zepp.db.importing");
    let _ = std::fs::remove_file(&staging);

    // SQLite online backup：源库可能正被上游应用打开（WAL 里还有未检查点的数据）。
    let from = Connection::open_with_flags(
        &source_db_path,
        OpenFlags::SQLITE_OPEN_READ_ONLY | OpenFlags::SQLITE_OPEN_NO_MUTEX,
    )?;
    let mut to = Connection::open(&staging)?;
    {
        let backup = rusqlite::backup::Backup::new(&from, &mut to)?;
        backup.run_to_completion(64, Duration::from_millis(10), None)?;
    }
    drop(to);
    drop(from);

    let check = Connection::open(&staging)?;
    let integrity: String = check.query_row("PRAGMA integrity_check", [], |row| row.get(0))?;
    if integrity != "ok" {
        let _ = std::fs::remove_file(&staging);
        return Err(ZeppBridgeError::DataUnavailable(format!(
            "源库完整性检查失败：{integrity}"
        )));
    }
    let copied_workouts: i64 = check
        .query_row("SELECT COUNT(*) FROM workouts", [], |row| row.get(0))
        .unwrap_or(0);
    drop(check);
    if copied_workouts != info.workouts {
        let _ = std::fs::remove_file(&staging);
        return Err(ZeppBridgeError::DataUnavailable(format!(
            "复制后的运动条数不一致：{} → {copied_workouts}",
            info.workouts
        )));
    }

    let target_db = target_dir.join("zepp.db");
    if target_db.exists() {
        let backup_name = format!("zepp.db.before-import-{}", crate::unique_suffix());
        std::fs::rename(&target_db, target_dir.join(backup_name))?;
    }
    std::fs::rename(&staging, &target_db)?;

    // 元数据：凭据本身仍在系统凭据存储里，按 user_id 读取。
    for name in ["auth.json", "auth.user-id", "official.json", "devices.json"] {
        let from = source_dir_path.join(name);
        if from.is_file() {
            let to = target_dir.join(name);
            std::fs::copy(&from, &to)?;
        }
    }

    Ok(ImportReport {
        schema_version: info.schema_version,
        workouts: copied_workouts,
        database_bytes: std::fs::metadata(&target_db)
            .map(|meta| meta.len())
            .unwrap_or(0),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::Database;

    fn temp_dir(label: &str) -> PathBuf {
        let dir =
            std::env::temp_dir().join(format!("pacewise-import-{label}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn imports_a_read_only_copy_and_keeps_the_source() {
        let source = temp_dir("source");
        let target = temp_dir("target");
        let db = Database::open_migrated(&source.join("zepp.db")).unwrap();
        db.conn
            .execute(
                "INSERT INTO workouts (workout_id, workout_type, start_time, end_time,
                                       source_scope, synced_at)
                 VALUES ('w1', 'run', '2026-01-01T00:00:00+00:00',
                         '2026-01-01T00:30:00+00:00', 'device', '2026-01-01T00:30:00+00:00')",
                [],
            )
            .unwrap();
        std::fs::write(source.join("auth.json"), "{\"version\":1}").unwrap();
        drop(db);

        let report = import_library(&source, &target).unwrap();
        assert_eq!(report.workouts, 1);
        assert!(target.join("zepp.db").is_file());
        assert!(target.join("auth.json").is_file());
        assert!(source.join("zepp.db").is_file());
    }

    #[test]
    fn refuses_a_newer_schema() {
        let source = temp_dir("newer-source");
        let target = temp_dir("newer-target");
        let db = Database::open_migrated(&source.join("zepp.db")).unwrap();
        db.conn
            .execute_batch(&format!(
                "PRAGMA user_version = {};",
                CURRENT_SCHEMA_VERSION + 1
            ))
            .unwrap();
        drop(db);
        assert!(import_library(&source, &target).is_err());
    }
}
