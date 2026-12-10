//! App 门面：Flutter（经 flutter_rust_bridge）只依赖这一层。
//!
//! 这里刻意保持窄：打开数据目录、官方授权、分析结果查询。业务 SQL、归一化、
//! 迁移都留在 `zeppbridge-core`，App 不复制任何一条规则。
//!
//! 现在还是纯 Rust API；接入 Flutter 后由 FRB 为这些类型生成 Dart 绑定，
//! 方法名和 DTO 字段保持不变。

use std::path::PathBuf;
use std::sync::atomic::AtomicBool;
use std::sync::Mutex;

use chrono::{NaiveDate, Utc};
use serde::Serialize;

pub use zeppbridge_core::analytics::{AbilityDimension, RunningAbilityProfile};
use zeppbridge_core::auth::{
    probe_region, AuthManager, AuthStatus as CoreAuthStatus, LoginCookie, LoginProbeError,
};
use zeppbridge_core::connectors::zepp::ZeppConnector;
use zeppbridge_core::fetcher::DataFetcher;
use zeppbridge_core::models::error::ZeppBridgeError;
pub use zeppbridge_core::models::{Workout, WorkoutRoutePoint, WorkoutSeries};
use zeppbridge_core::official::fetch::system_time_zone;
use zeppbridge_core::official::{
    current_generation, invalidate_pending_logins, AuthorizationRequest, ClaimOutcome,
    OfficialClient, OfficialStore,
};
pub use zeppbridge_core::storage::analytics::{
    LactateThreshold, LoadDay, LoadStatePoint, MetricSummary, PeriodBucket, PeriodStats,
    RecoveryDay, SleepSummary, SleepSummaryDay, TechnicalStats, TechnicalZoneStats,
    ThresholdReading, TrendPoint, WorkoutMonthSummary, WorkoutPower,
};
use zeppbridge_core::storage::configured_accounts;
pub use zeppbridge_core::storage::logbook::records::{
    Effort as PersonalRecordEffort, PersonalRecords,
};
pub use zeppbridge_core::storage::performance::{
    PerformanceEffort, PerformancePrediction, PerformanceSummary, TrainingZones,
};
use zeppbridge_core::storage::training_plan::DraftOrigin;
use zeppbridge_core::storage::training_plan::PublishRequest;
use zeppbridge_core::sync::{OfficialMode, OfficialSync, StreamStatus, SyncManager, SyncReport};
use zeppbridge_core::training_plan::{
    check_plan, standalone, PlanContext, PlanDocument, MAX_DAYS_AHEAD,
};

use zeppbridge_core::storage::Database;
pub use zeppbridge_core::storage::CURRENT_SCHEMA_VERSION;

/// FFI 边界上的稳定错误。Dart 按 `code` 决定重试、重新授权还是去设置。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AppError {
    pub code: String,
    pub message: String,
    pub retryable: bool,
}

impl From<ZeppBridgeError> for AppError {
    fn from(error: ZeppBridgeError) -> Self {
        Self {
            code: error.code().to_string(),
            message: error.user_message(),
            retryable: false,
        }
    }
}

impl AppError {
    fn from_login_probe(error: LoginProbeError) -> Self {
        Self {
            code: error.code.into(),
            message: error.message,
            retryable: error.retryable,
        }
    }
}

impl From<std::io::Error> for AppError {
    fn from(error: std::io::Error) -> Self {
        Self {
            code: "err.io".into(),
            message: error.to_string(),
            retryable: false,
        }
    }
}

impl From<serde_json::Error> for AppError {
    fn from(error: serde_json::Error) -> Self {
        Self {
            code: "err.json".into(),
            message: error.to_string(),
            retryable: false,
        }
    }
}

/// 手机本地的今天。课表的日期、7 天窗口都按它算。
fn local_today() -> NaiveDate {
    chrono::Local::now().date_naive()
}

fn parse_training_date(value: &str) -> Result<NaiveDate, AppError> {
    NaiveDate::parse_from_str(value, "%Y-%m-%d")
        .map_err(|_| ZeppBridgeError::ConfigError("日期必须采用 YYYY-MM-DD 格式".into()).into())
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AppInfo {
    pub data_dir: String,
    pub schema_version: i64,
    pub analytics_ready: bool,
}

pub struct WeeklyTrainingData {
    pub workouts: Vec<Workout>,
    pub summary: MetricSummary,
    pub baseline: MetricSummary,
    pub sleep: Option<SleepSummary>,
    pub recovery: Vec<RecoveryDay>,
    pub plan_review_json: Option<String>,
    pub running_review_json: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AuthStart {
    pub url: String,
    pub state: String,
    pub claim_secret: String,
    pub expires_in_seconds: u64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(tag = "status", rename_all = "snake_case")]
pub enum AuthPoll {
    Pending,
    Ready {
        user_id: String,
        nickname: Option<String>,
    },
    Denied,
    Expired,
    Failed,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AuthStatus {
    pub authorized: bool,
    pub user_id: Option<String>,
    pub nickname: Option<String>,
    pub expires_at: Option<i64>,
    pub needs_reauth: bool,
}

/// 高级数据（Zepp 账号自己的应用接口）连接状态。token 永远不出去。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AdvancedStatus {
    pub configured: bool,
    pub configuration_present: bool,
    pub credential_error: Option<String>,
    pub user_id: Option<String>,
    pub region_host: Option<String>,
    pub token_masked: Option<String>,
}

impl From<CoreAuthStatus> for AdvancedStatus {
    fn from(value: CoreAuthStatus) -> Self {
        Self {
            configured: value.configured,
            configuration_present: value.configuration_present,
            credential_error: value.credential_error,
            user_id: value.user_id,
            region_host: value.region_host,
            token_masked: value.token_masked,
        }
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SyncChannelSummary {
    pub channel: String,
    pub success: bool,
    pub records_written: i64,
    pub needs_reauth: bool,
    pub message: Option<String>,
    pub streams: Vec<SyncStreamSummary>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SyncAllSummary {
    pub success: bool,
    pub records_written: i64,
    pub analytics_updated: i64,
    pub channels: Vec<SyncChannelSummary>,
}

fn channel_from_report(channel: &str, report: SyncReport) -> SyncChannelSummary {
    SyncChannelSummary {
        channel: channel.into(),
        success: report.success,
        records_written: report.records_written,
        needs_reauth: false,
        message: report.message,
        streams: report
            .streams
            .into_iter()
            .map(|stream| SyncStreamSummary {
                stream: stream.stream,
                status: match stream.status {
                    StreamStatus::Success => "success",
                    StreamStatus::Failed => "failed",
                    StreamStatus::Unavailable => "unavailable",
                    StreamStatus::Unverified => "unverified",
                }
                .to_string(),
                records_written: stream.records_written,
                message: stream.message,
            })
            .collect(),
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SyncStreamSummary {
    pub stream: String,
    pub status: String,
    pub records_written: i64,
    pub message: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SyncReportSummary {
    pub success: bool,
    pub core_ok: bool,
    pub records_written: i64,
    pub message: Option<String>,
    pub cleanup_failed: bool,
    pub streams: Vec<SyncStreamSummary>,
}

impl From<SyncReport> for SyncReportSummary {
    fn from(report: SyncReport) -> Self {
        Self {
            success: report.success,
            core_ok: report.core_ok,
            records_written: report.records_written,
            message: report.message,
            cleanup_failed: report.cleanup_failed,
            streams: report
                .streams
                .into_iter()
                .map(|stream| SyncStreamSummary {
                    stream: stream.stream,
                    status: match stream.status {
                        StreamStatus::Success => "success",
                        StreamStatus::Failed => "failed",
                        StreamStatus::Unavailable => "unavailable",
                        StreamStatus::Unverified => "unverified",
                    }
                    .to_string(),
                    records_written: stream.records_written,
                    message: stream.message,
                })
                .collect(),
        }
    }
}

/// App 的唯一入口。生命周期内持有一个数据库连接和一个 tokio runtime。
pub struct AppCore {
    data_dir: PathBuf,
    db: Mutex<Database>,
    runtime: tokio::runtime::Runtime,
}

impl AppCore {
    pub fn open(data_dir: impl Into<PathBuf>) -> Result<Self, AppError> {
        let data_dir = data_dir.into();
        std::fs::create_dir_all(&data_dir)?;
        let db = Database::open_migrated(&data_dir.join("zepp.db"))?;
        // 迁移或大批量删除腾出的空闲页要等 VACUUM 才真正释放；那件事在后台
        // 线程里按阈值和退避做，不挡启动。
        zeppbridge_core::storage::spawn_storage_vacuum_worker(data_dir.clone());
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .enable_all()
            .build()?;
        Ok(Self {
            data_dir,
            db: Mutex::new(db),
            runtime,
        })
    }

    pub fn info(&self) -> Result<AppInfo, AppError> {
        let db = self.lock();
        Ok(AppInfo {
            data_dir: self.data_dir.to_string_lossy().to_string(),
            schema_version: CURRENT_SCHEMA_VERSION,
            analytics_ready: db.analytics_ready()?,
        })
    }

    /// 生成一次官方授权的浏览器地址。`claim_secret` 只留在本机，Dart 负责轮询。
    pub fn auth_start(&self) -> Result<AuthStart, AppError> {
        let request = AuthorizationRequest::new()?;
        Ok(AuthStart {
            url: request.start_url(),
            state: request.state.clone(),
            claim_secret: request.claim_secret().to_string(),
            expires_in_seconds: zeppbridge_core::official::AUTHORIZATION_WINDOW_SECONDS,
        })
    }

    pub fn auth_poll(&self, state: &str, claim_secret: &str) -> Result<AuthPoll, AppError> {
        let client = OfficialClient::new()?;
        match self
            .runtime
            .block_on(client.claim(state, claim_secret, Utc::now().timestamp()))?
        {
            ClaimOutcome::Pending => Ok(AuthPoll::Pending),
            ClaimOutcome::Denied => Ok(AuthPoll::Denied),
            ClaimOutcome::Expired => Ok(AuthPoll::Expired),
            ClaimOutcome::Failed => Ok(AuthPoll::Failed),
            ClaimOutcome::Ready(tokens) => {
                let nickname = self
                    .runtime
                    .block_on(client.profile(&tokens.access_token))
                    .ok()
                    .and_then(|profile| profile.nickname);
                let store = OfficialStore::new(&self.data_dir);
                let saved = store.save_login(
                    &tokens,
                    nickname.as_deref(),
                    Utc::now().timestamp(),
                    current_generation(),
                )?;
                if saved {
                    Ok(AuthPoll::Ready {
                        user_id: tokens.user_id,
                        nickname,
                    })
                } else {
                    Ok(AuthPoll::Expired)
                }
            }
        }
    }

    pub fn auth_status(&self) -> Result<AuthStatus, AppError> {
        let store = OfficialStore::new(&self.data_dir);
        let tokens = store.load()?;
        let meta = store.meta()?;
        let needs_reauth = meta.as_ref().is_some_and(|meta| meta.needs_reauth);
        let expires_at = tokens.as_ref().and_then(|tokens| tokens.expires_at);
        Ok(AuthStatus {
            authorized: tokens.is_some() && !needs_reauth,
            user_id: meta
                .as_ref()
                .map(|meta| meta.user_id.clone())
                .or_else(|| tokens.as_ref().map(|tokens| tokens.user_id.clone())),
            nickname: meta.and_then(|meta| meta.nickname),
            expires_at,
            needs_reauth,
        })
    }

    pub fn auth_disconnect(&self) -> Result<(), AppError> {
        let store = OfficialStore::new(&self.data_dir);
        store.disconnect()?;
        invalidate_pending_logins();
        Ok(())
    }

    /// 高级数据连接状态；token 不跨桥。
    pub fn advanced_status(&self) -> Result<AdvancedStatus, AppError> {
        Ok(AuthManager::new(self.data_dir.clone()).status()?.into())
    }

    /// 网页登录读到的 cookie / storage 对交给内核：解析 → 区域探测 → 账号核对 →
    /// 保存。返回 JSON：`{"state":"no_credentials"}` 或
    /// `{"state":"connected","userId":...,"regionHost":...,"confidence":...}`。
    pub fn advanced_login_scan_json(
        &self,
        cookies_json: &str,
        storage_json: &str,
        page_url: &str,
    ) -> Result<String, AppError> {
        let cookies: Vec<LoginCookie> =
            serde_json::from_str(cookies_json).map_err(|error| AppError {
                code: "err.login.cookies".into(),
                message: format!("登录凭据无法解析：{error}"),
                retryable: false,
            })?;
        let storage: Vec<LoginCookie> = serde_json::from_str(storage_json).unwrap_or_default();
        let Some(login) = zeppbridge_core::auth::parse_login_session(&cookies, &storage, page_url)
        else {
            return Ok(serde_json::json!({ "state": "no_credentials" }).to_string());
        };
        let winner = self
            .runtime
            .block_on(probe_region(
                &login.user_id,
                &login.app_token,
                login.region_hint.as_deref(),
            ))
            .map_err(AppError::from_login_probe)?;

        let known = configured_accounts(&self.data_dir);
        let official = OfficialStore::new(&self.data_dir)
            .meta()?
            .map(|meta| meta.user_id);
        if official
            .as_deref()
            .is_some_and(|user_id| user_id != winner.auth.user_id)
            || known.iter().any(|user_id| user_id != &winner.auth.user_id)
        {
            return Err(AppError {
                code: "err.login.other_account".into(),
                message: "高级数据登录的 Zepp 账号与当前库不是同一个，已取消保存".into(),
                retryable: false,
            });
        }
        {
            let db = self.lock();
            db.claim_library_for_login(&winner.auth.user_id, &known)?;
        }
        AuthManager::new(self.data_dir.clone()).save_auth(&winner.auth)?;
        Ok(serde_json::json!({
            "state": "connected",
            "userId": winner.auth.user_id,
            "regionHost": winner.auth.region_host,
            "confidence": winner.confidence,
        })
        .to_string())
    }

    pub fn advanced_disconnect(&self) -> Result<(), AppError> {
        AuthManager::new(self.data_dir.clone()).clear_auth()?;
        Ok(())
    }

    /// 桌面端「本地 AI」权限（JSON）。
    pub fn mcp_policy_json(&self) -> Result<String, AppError> {
        Ok(serde_json::to_string(&self.lock().mcp_policy()?)?)
    }

    pub fn set_mcp_policy_json(&self, json: &str) -> Result<(), AppError> {
        let policy: zeppbridge_core::access::McpPolicy =
            serde_json::from_str(json).map_err(|error| AppError {
                code: "err.mcp.policy".into(),
                message: format!("MCP 权限无法解析：{error}"),
                retryable: false,
            })?;
        let db = self.lock();
        db.set_mcp_policy(&policy)?;
        // 兼容旧的「允许 AI 直接发布」开关：policy 打开发布时同步置位。
        db.set_ai_may_publish_plans(policy.allow_publish)?;
        Ok(())
    }

    /// 同步两条通道：有高级数据时以它为主、官方授权补充；只有官方时只走官方。
    ///
    /// 这里另开 SQLite 连接：同步要拿跨进程写锁，不能和 UI 的读连接共用同一个
    /// `Database` 句柄。完成后主连接直接读 WAL 里的新数据。
    pub fn sync_all(&self, days: i64) -> Result<SyncAllSummary, AppError> {
        let days = days.clamp(1, 3650);
        let advanced = AuthManager::new(self.data_dir.clone()).load_auth();
        let official_connected = OfficialStore::new(&self.data_dir)
            .load()
            .map(|tokens| tokens.is_some())
            .unwrap_or(false);

        let mut channels = Vec::new();
        let advanced_auth = match advanced {
            Ok(auth) => auth,
            Err(error) => {
                channels.push(SyncChannelSummary {
                    channel: "advanced".into(),
                    success: false,
                    records_written: 0,
                    needs_reauth: error.needs_reauth(),
                    message: Some(error.user_message()),
                    streams: Vec::new(),
                });
                None
            }
        };

        if let Some(auth) = advanced_auth {
            let cancel = std::sync::Arc::new(AtomicBool::new(false));
            let user_id = auth.user_id.clone();
            let db = Database::open_without_migration(self.data_dir.join("zepp.db"))?;
            match ZeppConnector::with_cancel(auth, cancel.clone()).map(|connector| {
                SyncManager::new(DataFetcher::new(connector), db, cancel)
                    .with_data_dir(self.data_dir.clone())
                    .with_account(user_id)
            }) {
                Ok(manager) => match self.runtime.block_on(manager.history_sync_report(days)) {
                    Ok(report) => channels.push(channel_from_report("advanced", report)),
                    Err(error) => channels.push(SyncChannelSummary {
                        channel: "advanced".into(),
                        success: false,
                        records_written: 0,
                        needs_reauth: error.needs_reauth(),
                        message: Some(error.user_message()),
                        streams: Vec::new(),
                    }),
                },
                Err(error) => channels.push(SyncChannelSummary {
                    channel: "advanced".into(),
                    success: false,
                    records_written: 0,
                    needs_reauth: error.needs_reauth(),
                    message: Some(error.user_message()),
                    streams: Vec::new(),
                }),
            }
        }

        if official_connected {
            let cancel = std::sync::Arc::new(AtomicBool::new(false));
            let db = Database::open_without_migration(self.data_dir.join("zepp.db"))?;
            let time_zone = db.device_time_zone()?.unwrap_or_else(system_time_zone);
            let mode = if channels.iter().any(|channel| channel.channel == "advanced") {
                OfficialMode::Supplement
            } else {
                OfficialMode::Only
            };
            match OfficialSync::new(&self.data_dir, db, cancel, time_zone).map(|sync| (sync, mode))
            {
                Ok((sync, mode)) => match self.runtime.block_on(sync.run(days, mode, &|_| {})) {
                    Ok(report) => channels.push(channel_from_report("official", report)),
                    Err(error) => channels.push(SyncChannelSummary {
                        channel: "official".into(),
                        success: false,
                        records_written: 0,
                        needs_reauth: error.needs_reauth(),
                        message: Some(error.user_message()),
                        streams: Vec::new(),
                    }),
                },
                Err(error) => channels.push(SyncChannelSummary {
                    channel: "official".into(),
                    success: false,
                    records_written: 0,
                    needs_reauth: error.needs_reauth(),
                    message: Some(error.user_message()),
                    streams: Vec::new(),
                }),
            }
        }

        if channels.is_empty() {
            return Err(AppError {
                code: "err.auth.not_configured".into(),
                message: "还没有连接 Zepp 账号".into(),
                retryable: false,
            });
        }

        let analytics_updated = match self.recompute_analytics(days) {
            Ok(count) => count as i64,
            Err(error) => {
                channels.push(SyncChannelSummary {
                    channel: "analytics".into(),
                    success: false,
                    records_written: 0,
                    needs_reauth: false,
                    message: Some(error.message),
                    streams: Vec::new(),
                });
                0
            }
        };
        Ok(SyncAllSummary {
            success: channels
                .iter()
                .filter(|channel| channel.channel != "analytics")
                .all(|channel| channel.success),
            records_written: channels
                .iter()
                .filter(|channel| channel.channel != "analytics")
                .map(|channel| channel.records_written)
                .sum(),
            analytics_updated,
            channels,
        })
    }

    /// 兼容旧调用：只跑官方通道的入口，内部走 [`Self::sync_all`]。
    pub fn sync_official(&self, days: i64) -> Result<SyncReportSummary, AppError> {
        let summary = self.sync_all(days)?;
        let official = summary
            .channels
            .into_iter()
            .find(|channel| channel.channel == "official");
        match official {
            Some(channel) => Ok(SyncReportSummary {
                success: channel.success,
                core_ok: channel.success,
                records_written: channel.records_written,
                message: channel.message,
                cleanup_failed: false,
                streams: channel.streams,
            }),
            None => Err(AppError {
                code: "err.auth.not_configured".into(),
                message: "还没有连接 Zepp 官方授权".into(),
                retryable: false,
            }),
        }
    }

    /// 同步完成或算法版本变化后调用。第一次会回填两年。
    pub fn recompute_analytics(&self, window_days: i64) -> Result<usize, AppError> {
        Ok(self.lock().recompute_analytics(window_days)?)
    }

    pub fn metric_summary(&self, window_days: i64) -> Result<MetricSummary, AppError> {
        Ok(self.lock().metric_summary(window_days)?)
    }

    pub fn metric_trend(
        &self,
        metric: &str,
        window_days: i64,
    ) -> Result<Vec<TrendPoint>, AppError> {
        Ok(self.lock().metric_trend(metric, window_days)?)
    }

    pub fn load_distribution(&self, window_days: i64) -> Result<Vec<LoadDay>, AppError> {
        Ok(self.lock().load_distribution(window_days)?)
    }

    pub fn recovery_days(&self, window_days: i64) -> Result<Vec<RecoveryDay>, AppError> {
        Ok(self.lock().recovery_days(window_days)?)
    }

    /// 最近 `limit` 条运动记录，开始时间倒序。
    pub fn recent_workouts(&self, limit: i64) -> Result<Vec<Workout>, AppError> {
        let limit = usize::try_from(limit).unwrap_or(0).min(50);
        Ok(self.lock().get_recent_workouts(limit)?)
    }

    /// 一页运动记录，最新在前。
    pub fn workouts_page(&self, limit: i64, offset: i64) -> Result<Vec<Workout>, AppError> {
        let limit = usize::try_from(limit).unwrap_or(0).min(50);
        let offset = usize::try_from(offset).unwrap_or(0);
        Ok(self.lock().workouts_page(limit, offset)?)
    }

    pub fn workouts_page_between(
        &self,
        from: &str,
        to: &str,
        limit: i64,
        offset: i64,
    ) -> Result<Vec<Workout>, AppError> {
        let (from, to) = (parse_training_date(from)?, parse_training_date(to)?);
        let limit = usize::try_from(limit).unwrap_or(0).min(50);
        let offset = usize::try_from(offset).unwrap_or(0);
        Ok(self.lock().workouts_page_between(from, to, limit, offset)?)
    }

    pub fn running_review_json(&self, from: &str, to: &str) -> Result<String, AppError> {
        let (from, to) = (parse_training_date(from)?, parse_training_date(to)?);
        Ok(serde_json::to_string(
            &self.lock().running_review(from, to)?,
        )?)
    }

    pub fn taper_reference_json(&self) -> Result<String, AppError> {
        let end = local_today() - chrono::Duration::days(1);
        Ok(serde_json::to_string(&self.lock().taper_reference(end)?)?)
    }

    pub fn morning_guidance_json(&self) -> Result<String, AppError> {
        Ok(serde_json::to_string(
            &self.lock().morning_guidance(local_today())?,
        )?)
    }

    /// Resolve all inputs for a seven-day analysis using the same calendar dates.
    pub fn weekly_training_data(
        &self,
        from: &str,
        baseline_days: i64,
        include_recovery: bool,
        include_plan: bool,
    ) -> Result<WeeklyTrainingData, AppError> {
        let from = parse_training_date(from)?;
        let to = from + chrono::Duration::days(6);
        let db = self.lock();
        let workouts = db
            .workouts_page_between(from, to, usize::MAX, 0)?
            .into_iter()
            .filter(|workout| {
                zeppbridge_core::storage::logbook::RUN_TYPES
                    .contains(&workout.effective_type.as_str())
            })
            .collect();
        let (sleep, recovery) = if include_recovery {
            (
                Some(db.sleep_summary_between(from, to)?),
                db.recovery_days_between(from, to)?,
            )
        } else {
            (None, Vec::new())
        };
        let plan_review_json = if include_plan {
            Some(serde_json::to_string(&db.plan_review(from, to)?)?)
        } else {
            None
        };
        Ok(WeeklyTrainingData {
            workouts,
            summary: db.running_metric_summary_ending(7, to)?,
            baseline: db
                .running_metric_summary_ending(baseline_days, from - chrono::Duration::days(1))?,
            sleep,
            recovery,
            plan_review_json,
            running_review_json: serde_json::to_string(&db.running_review(from, to)?)?,
        })
    }

    /// 单条运动详情：汇总字段。
    pub fn workout_detail(&self, workout_id: &str) -> Result<Option<Workout>, AppError> {
        Ok(self.lock().get_workout_detail(workout_id)?)
    }

    /// 单条训练的可解释质量分。没有足够数据时分数为空。
    pub fn workout_quality_json(&self, workout_id: &str) -> Result<String, AppError> {
        Ok(serde_json::to_string(
            &self.lock().workout_quality(workout_id)?,
        )?)
    }

    /// 单条运动的逐点序列、轨迹和分段。
    pub fn workout_series(&self, workout_id: &str) -> Result<WorkoutSeries, AppError> {
        Ok(self.lock().get_workout_series(workout_id)?)
    }

    /// 单条运动的即时跑力。
    pub fn workout_power(&self, workout_id: &str) -> Result<Option<WorkoutPower>, AppError> {
        Ok(self.lock().workout_power(workout_id)?)
    }

    /// 这次训练是否参与成绩跑力、比赛预测和技术统计。
    pub fn workout_performance_included(&self, workout_id: &str) -> Result<bool, AppError> {
        Ok(self.lock().workout_performance_included(workout_id)?)
    }

    /// 切换训练是否参与跑力计算。
    pub fn set_workout_performance_included(
        &self,
        workout_id: &str,
        included: bool,
    ) -> Result<(), AppError> {
        Ok(self
            .lock()
            .set_workout_performance_included(workout_id, included)?)
    }

    /// 跑步五维能力画像与生物力学评估。
    pub fn ability_profile(&self, window_days: i64) -> Result<RunningAbilityProfile, AppError> {
        Ok(self.lock().ability_profile(window_days)?)
    }

    /// 成绩跑力与比赛成绩预测。
    pub fn performance_summary(&self) -> Result<PerformanceSummary, AppError> {
        Ok(self.lock().performance_summary()?)
    }

    /// 逐日成绩跑力趋势。
    pub fn performance_power_trend(&self, window_days: i64) -> Result<Vec<TrendPoint>, AppError> {
        Ok(self.lock().performance_power_trend(window_days)?)
    }

    /// 各距离的历史最佳与次佳成绩。
    pub fn personal_records(&self) -> Result<PersonalRecords, AppError> {
        Ok(self.lock().personal_records()?)
    }

    /// 当前跑力对应的训练配速区间。
    pub fn training_zones(&self) -> Result<TrainingZones, AppError> {
        Ok(self.lock().training_zones()?)
    }

    /// 逐日体能 / 疲劳 / 状况。
    pub fn load_state(&self, window_days: i64) -> Result<Vec<LoadStatePoint>, AppError> {
        Ok(self.lock().load_state(window_days)?)
    }

    /// 自然周 / 月 / 年 / 全部的跑步汇总。
    pub fn period_stats(&self, period: &str, offset: i64) -> Result<PeriodStats, AppError> {
        Ok(self.lock().period_stats(period, offset)?)
    }

    pub fn sport_period_stats(
        &self,
        period: &str,
        offset: i64,
        sport: &str,
    ) -> Result<PeriodStats, AppError> {
        Ok(self.lock().sport_period_stats(period, offset, sport)?)
    }

    /// 训练记录按月汇总。
    pub fn workout_months(&self) -> Result<Vec<WorkoutMonthSummary>, AppError> {
        Ok(self.lock().workout_months()?)
    }

    /// 按配速区间汇总的跑步技术指标。
    pub fn technical_stats(&self, window_days: i64) -> Result<TechnicalStats, AppError> {
        Ok(self.lock().technical_stats(window_days)?)
    }

    /// 最近若干天的夜间睡眠摘要。
    pub fn sleep_summary(&self, window_days: i64) -> Result<SleepSummary, AppError> {
        Ok(self.lock().sleep_summary(window_days)?)
    }

    /// 当前乳酸阈值心率与配速。
    pub fn lactate_threshold(&self) -> Result<LactateThreshold, AppError> {
        Ok(self.lock().lactate_threshold()?)
    }

    // -----------------------------------------------------------------------
    // 课表：书写格式与账本都以 JSON 过桥，草稿、预览、校验都在内核里。
    // -----------------------------------------------------------------------

    /// 现有生效课表（今天起 `days` 天）的书写格式，界面打开编辑器时用。
    pub fn plan_document_json(&self, days: i64) -> Result<String, AppError> {
        let days = days.clamp(1, MAX_DAYS_AHEAD + 1);
        let today = local_today();
        let to = today + chrono::Duration::days(days - 1);
        let overview = self.lock().plan_overview(today)?;
        let workouts: Vec<zeppbridge_core::training_plan::Workout> = overview
            .planned
            .into_iter()
            .filter(|workout| workout.date >= today && workout.date <= to)
            .collect();
        Ok(serde_json::to_string(&PlanDocument::from_workouts(
            &workouts, today, to,
        ))?)
    }

    /// 最近 `days` 天的课表完成情况与训练质量复盘。
    pub fn plan_review_json(&self, days: i64) -> Result<String, AppError> {
        let days = days.clamp(1, 366);
        let today = local_today();
        let from = today - chrono::Duration::days(days - 1);
        Ok(serde_json::to_string(
            &self.lock().plan_review(from, today)?,
        )?)
    }

    /// 手表上「按账本发过去的」与生效计划的对照。
    pub fn plan_overview_json(&self) -> Result<String, AppError> {
        Ok(serde_json::to_string(
            &self.lock().plan_overview(local_today())?,
        )?)
    }

    /// 只校验，不写库。
    pub fn plan_check_json(&self, document_json: &str) -> Result<String, AppError> {
        let document = parse_plan_document(document_json)?;
        let max_hr = self.lock().training_plan_max_hr()?;
        let check = check_plan(
            &document,
            PlanContext {
                today: local_today(),
                max_hr,
            },
        );
        Ok(serde_json::to_string(&check)?)
    }

    /// 发布前的逐日对比：不存草稿、不写库。
    pub fn plan_preview_json(&self, document_json: &str) -> Result<String, AppError> {
        let document = parse_plan_document(document_json)?;
        let preview = self
            .lock()
            .preview_plan_document(&document, local_today())?;
        Ok(serde_json::to_string(&preview)?)
    }

    /// 校验并保存草稿；有阻断级问题时 `draftId` 为空。
    pub fn plan_save_draft_json(&self, document_json: &str) -> Result<String, AppError> {
        let document = parse_plan_document(document_json)?;
        let result = standalone::draft_plan_with_origin(
            &self.data_dir,
            &document,
            local_today(),
            DraftOrigin::User,
        )?;
        Ok(serde_json::to_string(&result)?)
    }

    /// 把草稿推送到 Zepp。联网，调用方要放到后台线程。
    ///
    /// `confirm_clear` 是用户在界面上确认过「这次会清掉已推送的训练」。
    pub fn plan_publish_json(
        &self,
        draft_id: &str,
        confirm_clear: bool,
    ) -> Result<String, AppError> {
        let result = standalone::publish_draft_blocking_with(
            &self.data_dir,
            draft_id,
            local_today(),
            confirm_clear,
        )?;
        Ok(serde_json::to_string(&result)?)
    }

    /// 清空今天起 ZeppBridge 推送的全部课表。`confirm_clear` 必须由界面二次确认。
    pub fn plan_clear_json(&self, confirm_clear: bool) -> Result<String, AppError> {
        let result = standalone::publish_request_blocking_with(
            &self.data_dir,
            PublishRequest::Clear,
            local_today(),
            confirm_clear,
        )?;
        Ok(serde_json::to_string(&result)?)
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, Database> {
        self.db
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
    }
}

fn parse_plan_document(json: &str) -> Result<PlanDocument, AppError> {
    serde_json::from_str(json).map_err(|error| AppError {
        code: "err.training_plan.document".into(),
        message: format!("计划内容无法解析：{error}"),
        retryable: false,
    })
}

/// 查看一份已有 ZeppBridge 库的概况；不改文件。
pub fn inspect_library_json(path: &str) -> Result<String, AppError> {
    Ok(serde_json::to_string(
        &zeppbridge_core::storage::import_library::inspect_library(std::path::Path::new(path))?,
    )?)
}

/// 把已有 ZeppBridge 数据目录复制到 `target_dir`；必须在 `open` 之前调用。
pub fn import_library_json(source: &str, target_dir: &str) -> Result<String, AppError> {
    Ok(serde_json::to_string(
        &zeppbridge_core::storage::import_library::import_library(
            std::path::Path::new(source),
            std::path::Path::new(target_dir),
        )?,
    )?)
}
