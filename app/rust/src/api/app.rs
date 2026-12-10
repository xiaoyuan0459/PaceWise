//! Flutter 与 Rust 内核之间的窄接口。
//!
//! 只转发到 `zeppbridge_app::AppCore`，不在这里写业务逻辑。返回类型都是本文件
//! 定义的扁平 DTO，避免把内核依赖的类型直接暴露给 FRB 代码生成器。

use std::sync::OnceLock;

use anyhow::{anyhow, Result};
use zeppbridge_app::{
    AbilityDimension, AdvancedStatus, AppCore, AuthPoll, AuthStart, AuthStatus, LactateThreshold,
    LoadDay, LoadStatePoint, MetricSummary, PerformanceEffort, PerformancePrediction,
    PerformanceSummary, PeriodStats, PersonalRecordEffort, PersonalRecords, RecoveryDay,
    RunningAbilityProfile, SleepSummary, SyncAllSummary, SyncChannelSummary, SyncReportSummary,
    TechnicalStats, ThresholdReading, TrainingZones, TrendPoint, Workout, WorkoutMonthSummary,
    WorkoutPower, WorkoutRoutePoint, WorkoutSeries,
};

static CORE: OnceLock<AppCore> = OnceLock::new();

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[flutter_rust_bridge::frb(sync)]
pub fn open(data_dir: String) -> Result<AppInfo> {
    if let Some(core) = CORE.get() {
        return Ok(core.info().map_err(to_anyhow)?.into());
    }
    let core = AppCore::open(data_dir).map_err(to_anyhow)?;
    let info = core.info().map_err(to_anyhow)?.into();
    CORE.set(core)
        .map_err(|_| anyhow!("app already initialized"))?;
    Ok(info)
}

#[flutter_rust_bridge::frb(sync)]
pub fn info() -> Result<AppInfo> {
    Ok(core()?.info().map_err(to_anyhow)?.into())
}

#[flutter_rust_bridge::frb(sync)]
pub fn auth_start() -> Result<AuthStartDto> {
    Ok(core()?.auth_start().map_err(to_anyhow)?.into())
}

#[flutter_rust_bridge::frb(sync)]
pub fn auth_poll(state: String, claim_secret: String) -> Result<AuthPollDto> {
    let result = core()?.auth_poll(&state, &claim_secret);
    Ok(match result.map_err(to_anyhow)? {
        AuthPoll::Pending => AuthPollDto::status("pending"),
        AuthPoll::Ready { user_id, nickname } => AuthPollDto {
            status: "ready".into(),
            user_id: Some(user_id),
            nickname,
        },
        AuthPoll::Denied => AuthPollDto::status("denied"),
        AuthPoll::Expired => AuthPollDto::status("expired"),
        AuthPoll::Failed => AuthPollDto::status("failed"),
    })
}

#[flutter_rust_bridge::frb(sync)]
pub fn auth_status() -> Result<AuthStatusDto> {
    Ok(core()?.auth_status().map_err(to_anyhow)?.into())
}

#[flutter_rust_bridge::frb(sync)]
pub fn auth_disconnect() -> Result<()> {
    core()?.auth_disconnect().map_err(to_anyhow)
}

/// 高级数据（Zepp 账号自己的应用接口）连接状态。
#[flutter_rust_bridge::frb(sync)]
pub fn advanced_status() -> Result<AdvancedStatusDto> {
    Ok(core()?.advanced_status().map_err(to_anyhow)?.into())
}

/// 网页登录读到的 cookie / storage 对交给内核。返回 JSON：
/// `{"state":"no_credentials"}` 或
/// `{"state":"connected","userId":...,"regionHost":...,"confidence":...}`。
/// 联网探测区域，必须由 FRB 放到后台 worker。
pub fn advanced_login_scan_json(
    cookies_json: String,
    storage_json: String,
    page_url: String,
) -> Result<String> {
    core()?
        .advanced_login_scan_json(&cookies_json, &storage_json, &page_url)
        .map_err(to_anyhow)
}

#[flutter_rust_bridge::frb(sync)]
pub fn advanced_disconnect() -> Result<()> {
    core()?.advanced_disconnect().map_err(to_anyhow)
}

/// 桌面端「本地 AI」权限 JSON。
#[flutter_rust_bridge::frb(sync)]
pub fn mcp_policy_json() -> Result<String> {
    core()?.mcp_policy_json().map_err(to_anyhow)
}

#[flutter_rust_bridge::frb(sync)]
pub fn set_mcp_policy_json(json: String) -> Result<()> {
    core()?.set_mcp_policy_json(&json).map_err(to_anyhow)
}

/// 同步高级数据为主、官方授权补充；完成后内核回填分析结果。
pub fn sync_all(days: i64) -> Result<SyncAllSummaryDto> {
    Ok(core()?.sync_all(days).map_err(to_anyhow)?.into())
}

/// 从官方接口同步最近 `days` 天（兼容入口，内部走 sync_all）。
///
/// 不标记 `frb(sync)`：同步会阻塞数秒，必须由 FRB 放到后台 worker 上，
/// 不能卡住 Dart 的 UI 线程。
pub fn sync_official(days: i64) -> Result<SyncReportSummaryDto> {
    Ok(core()?.sync_official(days).map_err(to_anyhow)?.into())
}

/// 同步完成后或算法版本变化后调用。第一次会回填两年。
#[flutter_rust_bridge::frb(sync)]
pub fn recompute_analytics(window_days: i64) -> Result<i64> {
    Ok(core()?
        .recompute_analytics(window_days)
        .map_err(to_anyhow)? as i64)
}

/// 在 Rust 工作线程回填分析数据，避免阻塞 Flutter UI。
pub fn recompute_analytics_async(window_days: i64) -> Result<i64> {
    Ok(core()?
        .recompute_analytics(window_days)
        .map_err(to_anyhow)? as i64)
}

#[flutter_rust_bridge::frb(sync)]
pub fn metric_summary(window_days: i64) -> Result<MetricSummaryDto> {
    Ok(core()?
        .metric_summary(window_days)
        .map_err(to_anyhow)?
        .into())
}

#[flutter_rust_bridge::frb(sync)]
pub fn metric_trend(metric: String, window_days: i64) -> Result<Vec<TrendPointDto>> {
    Ok(core()?
        .metric_trend(&metric, window_days)
        .map_err(to_anyhow)?
        .into_iter()
        .map(TrendPointDto::from)
        .collect())
}

#[flutter_rust_bridge::frb(sync)]
pub fn load_distribution(window_days: i64) -> Result<Vec<LoadDayDto>> {
    Ok(core()?
        .load_distribution(window_days)
        .map_err(to_anyhow)?
        .into_iter()
        .map(LoadDayDto::from)
        .collect())
}

#[flutter_rust_bridge::frb(sync)]
pub fn recovery_days(window_days: i64) -> Result<Vec<RecoveryDayDto>> {
    Ok(core()?
        .recovery_days(window_days)
        .map_err(to_anyhow)?
        .into_iter()
        .map(RecoveryDayDto::from)
        .collect())
}

/// 最近 `limit` 条训练，开始时间倒序。
#[flutter_rust_bridge::frb(sync)]
pub fn recent_workouts(limit: i64) -> Result<Vec<WorkoutSummaryDto>> {
    let core = core()?;
    let workouts = core.recent_workouts(limit).map_err(to_anyhow)?;
    Ok(workouts
        .into_iter()
        .map(|workout| workout_summary(core, workout))
        .collect())
}

/// 一页训练记录，最新在前。
#[flutter_rust_bridge::frb(sync)]
pub fn workouts_page(limit: i64, offset: i64) -> Result<Vec<WorkoutSummaryDto>> {
    let core = core()?;
    let workouts = core.workouts_page(limit, offset).map_err(to_anyhow)?;
    Ok(workouts
        .into_iter()
        .map(|workout| workout_summary(core, workout))
        .collect())
}

#[flutter_rust_bridge::frb(sync)]
pub fn workouts_page_between(
    from: String,
    to: String,
    limit: i64,
    offset: i64,
) -> Result<Vec<WorkoutSummaryDto>> {
    let core = core()?;
    Ok(core
        .workouts_page_between(&from, &to, limit, offset)
        .map_err(to_anyhow)?
        .into_iter()
        .map(|workout| workout_summary(core, workout))
        .collect())
}

pub fn weekly_training_data(
    from: String,
    baseline_days: i64,
    include_recovery: bool,
    include_plan: bool,
) -> Result<WeeklyTrainingDataDto> {
    let core = core()?;
    let data = core
        .weekly_training_data(&from, baseline_days, include_recovery, include_plan)
        .map_err(to_anyhow)?;
    Ok(WeeklyTrainingDataDto {
        workouts: data
            .workouts
            .into_iter()
            .map(|workout| workout_summary(core, workout))
            .collect(),
        summary: data.summary.into(),
        baseline: data.baseline.into(),
        sleep: data.sleep.map(Into::into),
        recovery: data.recovery.into_iter().map(Into::into).collect(),
        plan_review_json: data.plan_review_json,
        running_review_json: data.running_review_json,
    })
}

pub struct WeeklyTrainingDataDto {
    pub workouts: Vec<WorkoutSummaryDto>,
    pub summary: MetricSummaryDto,
    pub baseline: MetricSummaryDto,
    pub sleep: Option<SleepSummaryDto>,
    pub recovery: Vec<RecoveryDayDto>,
    pub plan_review_json: Option<String>,
    pub running_review_json: String,
}

pub fn running_review_json(from: String, to: String) -> Result<String> {
    core()?.running_review_json(&from, &to).map_err(to_anyhow)
}

pub fn taper_reference_json() -> Result<String> {
    core()?.taper_reference_json().map_err(to_anyhow)
}

pub fn morning_guidance_json() -> Result<String> {
    core()?.morning_guidance_json().map_err(to_anyhow)
}

fn workout_summary(core: &AppCore, workout: Workout) -> WorkoutSummaryDto {
    let instant_power = core
        .workout_power(&workout.workout_id)
        .ok()
        .flatten()
        .and_then(|power| power.instant_power);
    WorkoutSummaryDto::new(workout, instant_power)
}

/// 单条训练的详情：汇总字段、每公里分段和降采样后的轨迹。
///
/// 轨迹最多 1000 个点，断点（`segmentStart`）全部保留，地图上不会把两段
/// GPS 断开的轨迹连成一条直线。
#[flutter_rust_bridge::frb(sync)]
pub fn workout_detail(workout_id: String) -> Result<Option<WorkoutDetailDto>> {
    let core = core()?;
    let Some(workout) = core.workout_detail(&workout_id).map_err(to_anyhow)? else {
        return Ok(None);
    };
    let series = core.workout_series(&workout_id).map_err(to_anyhow)?;
    let power = core.workout_power(&workout_id).map_err(to_anyhow)?;
    let performance_included = core
        .workout_performance_included(&workout_id)
        .map_err(to_anyhow)?;
    Ok(Some(WorkoutDetailDto::new(
        workout,
        &series,
        power,
        performance_included,
    )))
}

/// 单次训练的质量分与分项解释。
#[flutter_rust_bridge::frb(sync)]
pub fn workout_quality_json(workout_id: String) -> Result<String> {
    core()?.workout_quality_json(&workout_id).map_err(to_anyhow)
}

/// 切换这次训练是否纳入成绩跑力、比赛预测和技术统计。
#[flutter_rust_bridge::frb(sync)]
pub fn set_workout_performance_included(workout_id: String, included: bool) -> Result<()> {
    core()?
        .set_workout_performance_included(&workout_id, included)
        .map_err(to_anyhow)
}

/// 成绩跑力与比赛成绩预测。
#[flutter_rust_bridge::frb(sync)]
pub fn performance_summary() -> Result<PerformanceSummaryDto> {
    Ok(core()?.performance_summary().map_err(to_anyhow)?.into())
}

/// 跑步五维能力分析。
#[flutter_rust_bridge::frb(sync)]
pub fn ability_profile(window_days: i64) -> Result<RunningAbilityProfileDto> {
    Ok(core()?
        .ability_profile(window_days)
        .map_err(to_anyhow)?
        .into())
}

/// 逐日成绩跑力趋势。
#[flutter_rust_bridge::frb(sync)]
pub fn performance_power_trend(window_days: i64) -> Result<Vec<TrendPointDto>> {
    Ok(core()?
        .performance_power_trend(window_days)
        .map_err(to_anyhow)?
        .into_iter()
        .map(TrendPointDto::from)
        .collect())
}

/// 各距离的历史最佳与次佳成绩。
#[flutter_rust_bridge::frb(sync)]
pub fn personal_records() -> Result<PersonalRecordsDto> {
    Ok(core()?.personal_records().map_err(to_anyhow)?.into())
}

/// 当前跑力对应的训练配速区间。
#[flutter_rust_bridge::frb(sync)]
pub fn training_zones() -> Result<TrainingZonesDto> {
    Ok(core()?.training_zones().map_err(to_anyhow)?.into())
}

/// 逐日体能 / 疲劳 / 状况。
#[flutter_rust_bridge::frb(sync)]
pub fn load_state(window_days: i64) -> Result<Vec<LoadStatePointDto>> {
    Ok(core()?
        .load_state(window_days)
        .map_err(to_anyhow)?
        .into_iter()
        .map(LoadStatePointDto::from)
        .collect())
}

/// 自然周 / 月 / 年 / 全部的跑步汇总。
#[flutter_rust_bridge::frb(sync)]
pub fn period_stats(period: String, offset: i64) -> Result<PeriodStatsDto> {
    Ok(core()?
        .period_stats(&period, offset)
        .map_err(to_anyhow)?
        .into())
}

pub fn sport_period_stats(period: String, offset: i64, sport: String) -> Result<PeriodStatsDto> {
    Ok(core()?
        .sport_period_stats(&period, offset, &sport)
        .map_err(to_anyhow)?
        .into())
}

/// 训练记录按月汇总，列表页的月份标题用。
#[flutter_rust_bridge::frb(sync)]
pub fn workout_months() -> Result<Vec<WorkoutMonthSummaryDto>> {
    Ok(core()?
        .workout_months()
        .map_err(to_anyhow)?
        .into_iter()
        .map(WorkoutMonthSummaryDto::from)
        .collect())
}

/// 最近 `window_days` 天按配速区间汇总的跑步技术指标。
#[flutter_rust_bridge::frb(sync)]
pub fn technical_stats(window_days: i64) -> Result<TechnicalStatsDto> {
    Ok(core()?
        .technical_stats(window_days)
        .map_err(to_anyhow)?
        .into())
}

/// 最近 `window_days` 天的夜间睡眠摘要。
#[flutter_rust_bridge::frb(sync)]
pub fn sleep_summary(window_days: i64) -> Result<SleepSummaryDto> {
    Ok(core()?
        .sleep_summary(window_days)
        .map_err(to_anyhow)?
        .into())
}

/// 当前乳酸阈值心率与配速。
#[flutter_rust_bridge::frb(sync)]
pub fn lactate_threshold() -> Result<LactateThresholdDto> {
    Ok(core()?.lactate_threshold().map_err(to_anyhow)?.into())
}

fn core() -> Result<&'static AppCore> {
    CORE.get()
        .ok_or_else(|| anyhow!("app not initialized; call open(dataDir) first"))
}

fn to_anyhow(error: zeppbridge_app::AppError) -> anyhow::Error {
    anyhow!("{}: {}", error.code, error.message)
}

/// 查看一份已有 ZeppBridge 库的概况；不改文件。
#[flutter_rust_bridge::frb(sync)]
pub fn inspect_library_json(path: String) -> Result<String> {
    zeppbridge_app::inspect_library_json(&path).map_err(to_anyhow)
}

/// 把已有 ZeppBridge 数据目录复制到 `target_dir`；必须在 `open` 之前调用。
pub fn import_library_json(source: String, target_dir: String) -> Result<String> {
    zeppbridge_app::import_library_json(&source, &target_dir).map_err(to_anyhow)
}

/// 最近若干天的课表完成情况与质量复盘。
pub fn plan_review_json(days: i64) -> Result<String> {
    core()?.plan_review_json(days).map_err(to_anyhow)
}

#[derive(Debug, Clone)]
pub struct AppInfo {
    pub data_dir: String,
    pub schema_version: i64,
    pub analytics_ready: bool,
}

impl From<zeppbridge_app::AppInfo> for AppInfo {
    fn from(value: zeppbridge_app::AppInfo) -> Self {
        Self {
            data_dir: value.data_dir,
            schema_version: value.schema_version,
            analytics_ready: value.analytics_ready,
        }
    }
}

#[derive(Debug, Clone)]
pub struct AuthStartDto {
    pub url: String,
    pub state: String,
    pub claim_secret: String,
    pub expires_in_seconds: u64,
}

impl From<AuthStart> for AuthStartDto {
    fn from(value: AuthStart) -> Self {
        Self {
            url: value.url,
            state: value.state,
            claim_secret: value.claim_secret,
            expires_in_seconds: value.expires_in_seconds,
        }
    }
}

#[derive(Debug, Clone)]
pub struct AuthPollDto {
    pub status: String,
    pub user_id: Option<String>,
    pub nickname: Option<String>,
}

impl AuthPollDto {
    fn status(status: &str) -> Self {
        Self {
            status: status.into(),
            user_id: None,
            nickname: None,
        }
    }
}

#[derive(Debug, Clone)]
pub struct AuthStatusDto {
    pub authorized: bool,
    pub user_id: Option<String>,
    pub nickname: Option<String>,
    pub expires_at: Option<i64>,
    pub needs_reauth: bool,
}

impl From<AuthStatus> for AuthStatusDto {
    fn from(value: AuthStatus) -> Self {
        Self {
            authorized: value.authorized,
            user_id: value.user_id,
            nickname: value.nickname,
            expires_at: value.expires_at,
            needs_reauth: value.needs_reauth,
        }
    }
}

#[derive(Debug, Clone)]
pub struct AdvancedStatusDto {
    pub configured: bool,
    pub configuration_present: bool,
    pub credential_error: Option<String>,
    pub user_id: Option<String>,
    pub region_host: Option<String>,
    pub token_masked: Option<String>,
}

impl From<AdvancedStatus> for AdvancedStatusDto {
    fn from(value: AdvancedStatus) -> Self {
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

#[derive(Debug, Clone)]
pub struct SyncStreamSummaryDto {
    pub stream: String,
    pub status: String,
    pub records_written: i64,
    pub message: Option<String>,
}

#[derive(Debug, Clone)]
pub struct SyncReportSummaryDto {
    pub success: bool,
    pub core_ok: bool,
    pub records_written: i64,
    pub message: Option<String>,
    pub cleanup_failed: bool,
    pub streams: Vec<SyncStreamSummaryDto>,
}

impl From<SyncReportSummary> for SyncReportSummaryDto {
    fn from(value: SyncReportSummary) -> Self {
        Self {
            success: value.success,
            core_ok: value.core_ok,
            records_written: value.records_written,
            message: value.message,
            cleanup_failed: value.cleanup_failed,
            streams: value
                .streams
                .into_iter()
                .map(|stream| SyncStreamSummaryDto {
                    stream: stream.stream,
                    status: stream.status,
                    records_written: stream.records_written,
                    message: stream.message,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct SyncChannelSummaryDto {
    pub channel: String,
    pub success: bool,
    pub records_written: i64,
    pub needs_reauth: bool,
    pub message: Option<String>,
    pub streams: Vec<SyncStreamSummaryDto>,
}

#[derive(Debug, Clone)]
pub struct SyncAllSummaryDto {
    pub success: bool,
    pub records_written: i64,
    pub analytics_updated: i64,
    pub channels: Vec<SyncChannelSummaryDto>,
}

impl From<SyncChannelSummary> for SyncChannelSummaryDto {
    fn from(value: SyncChannelSummary) -> Self {
        Self {
            channel: value.channel,
            success: value.success,
            records_written: value.records_written,
            needs_reauth: value.needs_reauth,
            message: value.message,
            streams: value
                .streams
                .into_iter()
                .map(|stream| SyncStreamSummaryDto {
                    stream: stream.stream,
                    status: stream.status,
                    records_written: stream.records_written,
                    message: stream.message,
                })
                .collect(),
        }
    }
}

impl From<SyncAllSummary> for SyncAllSummaryDto {
    fn from(value: SyncAllSummary) -> Self {
        Self {
            success: value.success,
            records_written: value.records_written,
            analytics_updated: value.analytics_updated,
            channels: value.channels.into_iter().map(Into::into).collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct MetricSummaryDto {
    pub window_days: i64,
    pub current_power: Option<f64>,
    pub previous_power: Option<f64>,
    pub distance_meters: f64,
    pub previous_distance_meters: f64,
    pub avg_pace_sec_per_km: Option<f64>,
    pub previous_avg_pace_sec_per_km: Option<f64>,
    pub training_load: Option<f64>,
    pub previous_training_load: Option<f64>,
    pub training_load_score: Option<u32>,
    pub previous_training_load_score: Option<u32>,
    pub recovery_ratio: Option<f64>,
    pub previous_recovery_ratio: Option<f64>,
    pub workouts: i64,
    pub previous_workouts: i64,
}

impl From<MetricSummary> for MetricSummaryDto {
    fn from(value: MetricSummary) -> Self {
        Self {
            window_days: value.window_days,
            current_power: value.current_power,
            previous_power: value.previous_power,
            distance_meters: value.distance_meters,
            previous_distance_meters: value.previous_distance_meters,
            avg_pace_sec_per_km: value.avg_pace_sec_per_km,
            previous_avg_pace_sec_per_km: value.previous_avg_pace_sec_per_km,
            training_load: value.training_load,
            previous_training_load: value.previous_training_load,
            training_load_score: value.training_load_score,
            previous_training_load_score: value.previous_training_load_score,
            recovery_ratio: value.recovery_ratio,
            previous_recovery_ratio: value.previous_recovery_ratio,
            workouts: value.workouts,
            previous_workouts: value.previous_workouts,
        }
    }
}

#[derive(Debug, Clone)]
pub struct TrendPointDto {
    pub date: String,
    pub value: f64,
}

impl From<TrendPoint> for TrendPointDto {
    fn from(value: TrendPoint) -> Self {
        Self {
            date: value.date,
            value: value.value,
        }
    }
}

#[derive(Debug, Clone)]
pub struct LoadDayDto {
    pub date: String,
    pub trimp: Option<f64>,
    pub display_load: Option<u32>,
}

impl From<LoadDay> for LoadDayDto {
    fn from(value: LoadDay) -> Self {
        Self {
            date: value.date,
            trimp: value.trimp,
            display_load: value.display_load,
        }
    }
}

#[derive(Debug, Clone)]
pub struct RecoveryDayDto {
    pub date: String,
    pub recovery_score: Option<i64>,
    pub fully_recovered: Option<bool>,
}

impl From<RecoveryDay> for RecoveryDayDto {
    fn from(value: RecoveryDay) -> Self {
        Self {
            date: value.date,
            recovery_score: value.recovery_score,
            fully_recovered: value.fully_recovered,
        }
    }
}

/// 训练列表用的精简字段，屏幕之外的字段留给内核的单条详情查询。
#[derive(Debug, Clone)]
pub struct WorkoutSummaryDto {
    pub workout_id: String,
    /// 展示用类型：用户修正优先，其次是归一化结果。
    pub workout_type: String,
    /// 用户给自定义类型起的名字，只有未知编号才会有。
    pub custom_label: Option<String>,
    pub start_time_ms: i64,
    pub duration_seconds: i64,
    pub distance_meters: Option<f64>,
    /// 按总时长与距离估算；没有距离的记录为 `None`。
    pub avg_pace_sec_per_km: Option<f64>,
    pub avg_hr: Option<i32>,
    pub training_load: Option<f64>,
    /// 这次训练的即时跑力。
    pub instant_power: Option<f64>,
}

impl WorkoutSummaryDto {
    fn new(value: Workout, instant_power: Option<f64>) -> Self {
        let duration_seconds = (value.end_time - value.start_time).num_seconds().max(0);
        let avg_pace_sec_per_km = value
            .distance_meters
            .filter(|meters| *meters > 0.0)
            .map(|meters| duration_seconds as f64 * 1000.0 / meters);
        Self {
            workout_id: value.workout_id,
            workout_type: value.effective_type,
            custom_label: value.custom_label,
            start_time_ms: value.start_time.timestamp_millis(),
            duration_seconds,
            distance_meters: value.distance_meters,
            avg_pace_sec_per_km,
            avg_hr: value.avg_hr,
            training_load: value.training_load,
            instant_power,
        }
    }
}

impl From<Workout> for WorkoutSummaryDto {
    fn from(value: Workout) -> Self {
        Self::new(value, None)
    }
}

#[derive(Debug, Clone)]
pub struct WorkoutSplitDto {
    pub index: i32,
    pub distance_meters: f64,
    pub duration_seconds: i64,
    pub pace_sec_per_km: Option<f64>,
    pub avg_hr: Option<i32>,
    pub max_hr: Option<i32>,
    pub elevation_gain_m: Option<f64>,
    pub elevation_loss_m: Option<f64>,
    pub partial: bool,
}

#[derive(Debug, Clone)]
pub struct RoutePointDto {
    pub latitude: f64,
    pub longitude: f64,
    pub altitude_m: Option<f64>,
    /// 这里开始新的一段轨迹（上一段和它之间有 GPS 断点）。
    pub segment_start: bool,
}

#[derive(Debug, Clone)]
pub struct HeartRateZoneDto {
    pub index: i32,
    pub upper_bound_bpm: i32,
    pub seconds: i64,
}

#[derive(Debug, Clone)]
pub struct WorkoutChartPointDto {
    pub timestamp: String,
    pub value: f64,
}

#[derive(Debug, Clone)]
pub struct WorkoutChartSeriesDto {
    pub metric: String,
    pub points: Vec<WorkoutChartPointDto>,
}

/// 训练详情页只接收有上限的图表点、汇总、分段和轨迹。
#[derive(Debug, Clone)]
pub struct WorkoutDetailDto {
    pub workout_id: String,
    pub workout_type: String,
    pub custom_label: Option<String>,
    pub start_time_ms: i64,
    pub duration_seconds: i64,
    /// 去掉暂停后的运动时长。
    pub moving_seconds: Option<i64>,
    pub distance_meters: Option<f64>,
    pub avg_pace_sec_per_km: Option<f64>,
    pub avg_hr: Option<i32>,
    pub max_hr: Option<i32>,
    pub calories: Option<i32>,
    pub training_load: Option<f64>,
    pub elevation_gain_m: Option<f64>,
    pub elevation_loss_m: Option<f64>,
    pub avg_cadence_spm: Option<f64>,
    pub avg_stride_cm: Option<f64>,
    pub avg_ground_contact_ms: Option<f64>,
    pub avg_vertical_oscillation_mm: Option<f64>,
    pub avg_vertical_ratio_pct: Option<f64>,
    /// 这次训练的即时跑力，来自内核的稳定段分析。
    pub instant_power: Option<f64>,
    pub gap_pace_sec_per_km: Option<f64>,
    pub aerobic_efficiency: Option<f64>,
    pub power_stable_seconds: i64,
    /// `high` / `medium` / `low`。
    pub power_confidence: String,
    pub hr_zones: Vec<HeartRateZoneDto>,
    pub splits: Vec<WorkoutSplitDto>,
    pub chart_series: Option<Vec<WorkoutChartSeriesDto>>,
    pub route: Vec<RoutePointDto>,
    /// 是否参与成绩跑力、比赛预测和技术统计。
    pub performance_included: bool,
}

impl WorkoutDetailDto {
    fn new(
        workout: Workout,
        series: &WorkoutSeries,
        power: Option<WorkoutPower>,
        performance_included: bool,
    ) -> Self {
        let duration_seconds = (workout.end_time - workout.start_time).num_seconds().max(0);
        let moving_seconds = workout.moving_seconds.filter(|seconds| *seconds > 0);
        let avg_pace_sec_per_km = workout
            .distance_meters
            .filter(|meters| *meters > 0.0)
            .map(|meters| moving_seconds.unwrap_or(duration_seconds) as f64 * 1000.0 / meters);
        let splits = series
            .splits
            .iter()
            .map(|split| WorkoutSplitDto {
                index: split.index,
                distance_meters: split.distance_m,
                duration_seconds: split.duration_seconds,
                pace_sec_per_km: (split.distance_m > 0.0)
                    .then(|| split.duration_seconds as f64 * 1000.0 / split.distance_m),
                avg_hr: split.avg_hr,
                max_hr: split.max_hr,
                elevation_gain_m: split.elevation_gain_m,
                elevation_loss_m: split.elevation_loss_m,
                partial: split.partial,
            })
            .collect();
        let power = power.unwrap_or_default();
        let hr_zones = workout
            .hr_zones
            .iter()
            .map(|zone| HeartRateZoneDto {
                index: zone.index,
                upper_bound_bpm: zone.upper_bound_bpm,
                seconds: zone.seconds,
            })
            .collect();
        Self {
            workout_type: workout.effective_type,
            custom_label: workout.custom_label,
            start_time_ms: workout.start_time.timestamp_millis(),
            duration_seconds,
            moving_seconds,
            distance_meters: workout.distance_meters,
            avg_pace_sec_per_km,
            avg_hr: workout.avg_hr,
            max_hr: workout.max_hr,
            calories: workout.calories,
            training_load: workout.training_load,
            elevation_gain_m: workout.elevation_gain_m.or(series.summary.elevation_gain_m),
            elevation_loss_m: workout.elevation_loss_m.or(series.summary.elevation_loss_m),
            avg_cadence_spm: workout.avg_cadence_spm.or(series.summary.average_cadence),
            avg_stride_cm: workout.avg_stride_cm.or(series.summary.average_stride_cm),
            avg_ground_contact_ms: series.summary.average_ground_contact_ms,
            avg_vertical_oscillation_mm: series.summary.average_vertical_oscillation_mm,
            avg_vertical_ratio_pct: series.summary.average_vertical_ratio_pct,
            instant_power: power.instant_power,
            gap_pace_sec_per_km: power.gap_pace_sec_km,
            aerobic_efficiency: power.aerobic_efficiency,
            power_stable_seconds: power.stable_seconds,
            power_confidence: power.confidence,
            hr_zones,
            splits,
            chart_series: Some(workout_chart_series(series)),
            route: downsample_route(&series.route, 1_000),
            workout_id: workout.workout_id,
            performance_included,
        }
    }
}

fn workout_chart_series(series: &WorkoutSeries) -> Vec<WorkoutChartSeriesDto> {
    const MAX_POINTS: usize = 120;
    let metrics = [
        "pace",
        "heart_rate",
        "cadence",
        "stride",
        "altitude",
        "power",
        "ground_contact",
        "vertical_oscillation",
        "vertical_ratio",
    ];
    let mut measured = metrics.map(|_| Vec::new());
    for sample in &series.samples {
        let pace = sample
            .speed
            .filter(|speed| speed.is_finite() && *speed > 0.0)
            .map(|speed| 1000.0 / speed)
            .or_else(|| sample.pace.map(|minutes| minutes * 60.0));
        let values = [
            pace,
            sample.heart_rate.map(f64::from),
            sample.cadence,
            sample.stride_cm,
            sample.altitude_m,
            sample.power_watts,
            sample.ground_contact_ms,
            sample.vertical_oscillation_mm,
            sample.vertical_ratio_pct,
        ];
        for (index, (points, value)) in measured.iter_mut().zip(values).enumerate() {
            if let Some(value) = value
                .filter(|value| value.is_finite() && (metrics[index] == "altitude" || *value > 0.0))
            {
                points.push((sample.timestamp.as_str(), value));
            }
        }
    }
    metrics
        .iter()
        .zip(measured)
        .filter_map(|(metric, points)| {
            let count = points.len();
            if count < 2 {
                return None;
            }
            let points = (0..count.min(MAX_POINTS))
                .map(|index| {
                    let (timestamp, value) =
                        points[index * (count - 1) / (count.min(MAX_POINTS) - 1)];
                    WorkoutChartPointDto {
                        timestamp: timestamp.to_owned(),
                        value,
                    }
                })
                .collect();
            Some(WorkoutChartSeriesDto {
                metric: (*metric).to_owned(),
                points,
            })
        })
        .collect()
}

/// 轨迹降采样到 `limit` 个点以内；段首、段尾和断点全部保留。
fn downsample_route(route: &[WorkoutRoutePoint], limit: usize) -> Vec<RoutePointDto> {
    if route.is_empty() {
        return Vec::new();
    }
    let stride = route.len().div_ceil(limit.max(1));
    let mut points = Vec::with_capacity(limit + 8);
    for (index, point) in route.iter().enumerate() {
        let last = index + 1 == route.len();
        let next_starts = route.get(index + 1).is_some_and(|next| next.segment_start);
        if index % stride == 0 || point.segment_start || next_starts || last {
            points.push(RoutePointDto {
                latitude: point.latitude,
                longitude: point.longitude,
                altitude_m: point.altitude_m,
                segment_start: point.segment_start,
            });
        }
    }
    points
}

#[derive(Debug, Clone)]
pub struct PerformanceEffortDto {
    pub distance_meters: f64,
    pub duration_seconds: i64,
    pub workout_id: String,
    pub date: String,
    pub power: f64,
    /// `race` / `splits` / `whole`。
    pub method: String,
    pub name: Option<String>,
}

#[derive(Debug, Clone)]
pub struct RacePredictionDto {
    pub distance_meters: f64,
    pub time_seconds: i64,
    pub pace_sec_per_km: f64,
    pub low_seconds: i64,
    pub high_seconds: i64,
    /// `race` / `recent` / `model`。
    pub source: String,
    /// `high` / `medium` / `low`。
    pub confidence: String,
}

#[derive(Debug, Clone)]
pub struct PerformanceSummaryDto {
    pub window_days: i64,
    pub power: Option<f64>,
    pub prediction_power: Option<f64>,
    pub previous_power: Option<f64>,
    pub best_5k: Option<PerformanceEffortDto>,
    pub best_10k: Option<PerformanceEffortDto>,
    /// 参与综合跑力的最好成绩，按距离从短到长。
    pub efforts: Vec<PerformanceEffortDto>,
    /// 综合可信度：`high` / `medium` / `low`。
    pub confidence: String,
    pub riegel_exponent: Option<f64>,
    pub predictions: Vec<RacePredictionDto>,
}

#[derive(Debug, Clone)]
pub struct AbilityDimensionDto {
    pub key: String,
    pub score: Option<f64>,
    pub balance_delta: Option<f64>,
    pub normalized: Option<f64>,
}

#[derive(Debug, Clone)]
pub struct RunningAbilityProfileDto {
    pub baseline_power: Option<f64>,
    pub dimensions: Vec<AbilityDimensionDto>,
    pub profile_type: String,
    pub strongest_dimension: Option<String>,
    pub limiting_dimension: Option<String>,
    pub covered_dimensions: u8,
}

impl From<RunningAbilityProfile> for RunningAbilityProfileDto {
    fn from(value: RunningAbilityProfile) -> Self {
        Self {
            baseline_power: value.baseline_power,
            dimensions: value
                .dimensions
                .into_iter()
                .map(|dimension| AbilityDimensionDto {
                    key: dimension.key.to_string(),
                    score: dimension.score,
                    balance_delta: dimension.balance_delta,
                    normalized: dimension.normalized,
                })
                .collect(),
            profile_type: value.profile_type.to_string(),
            strongest_dimension: dimension_opt(value.strongest_dimension),
            limiting_dimension: dimension_opt(value.limiting_dimension),
            covered_dimensions: value.covered_dimensions,
        }
    }
}

fn dimension_opt(value: Option<&'static str>) -> Option<String> {
    value.map(ToString::to_string)
}

impl From<PerformanceSummary> for PerformanceSummaryDto {
    fn from(value: PerformanceSummary) -> Self {
        let effort = |effort: PerformanceEffort| PerformanceEffortDto {
            distance_meters: effort.distance_m,
            duration_seconds: effort.duration_seconds,
            workout_id: effort.workout_id,
            date: effort.date,
            power: effort.power,
            method: effort.method,
            name: effort.name,
        };
        let prediction = |prediction: PerformancePrediction| RacePredictionDto {
            distance_meters: prediction.distance_m,
            time_seconds: prediction.time_seconds,
            pace_sec_per_km: prediction.pace_sec_per_km,
            low_seconds: prediction.low_seconds,
            high_seconds: prediction.high_seconds,
            source: prediction.source,
            confidence: prediction.confidence,
        };
        Self {
            window_days: value.window_days,
            power: value.power,
            prediction_power: value.prediction_power,
            previous_power: value.previous_power,
            best_5k: value.best_5k.map(effort),
            best_10k: value.best_10k.map(effort),
            efforts: value.efforts.into_iter().map(effort).collect(),
            confidence: value.confidence,
            riegel_exponent: value.riegel_exponent,
            predictions: value.predictions.into_iter().map(prediction).collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct RecordEffortDto {
    pub seconds: i64,
    /// `samples` / `splits` / `whole` / `race`。
    pub method: String,
    pub workout_id: Option<String>,
    pub race_id: Option<i64>,
    pub race_name: Option<String>,
    /// 本地日期。
    pub date: String,
}

#[derive(Debug, Clone)]
pub struct PersonalRecordDto {
    /// `5k` / `10k` / `half` / `marathon`。
    pub key: String,
    pub distance_meters: f64,
    pub best: Option<RecordEffortDto>,
    /// 其它几次最快的（不同运动），慢的在后。
    pub runners_up: Vec<RecordEffortDto>,
}

#[derive(Debug, Clone)]
pub struct PersonalRecordsDto {
    pub records: Vec<PersonalRecordDto>,
    pub runs_scanned: i64,
}

impl From<PersonalRecords> for PersonalRecordsDto {
    fn from(value: PersonalRecords) -> Self {
        let effort = |effort: PersonalRecordEffort| RecordEffortDto {
            seconds: effort.seconds,
            method: effort.method.to_string(),
            workout_id: effort.workout_id,
            race_id: effort.race_id,
            race_name: effort.race_name,
            date: effort.date,
        };
        Self {
            runs_scanned: value.runs_scanned as i64,
            records: value
                .records
                .into_iter()
                .map(|record| PersonalRecordDto {
                    key: record.key.to_string(),
                    distance_meters: record.distance_m,
                    best: record.best.map(effort),
                    runners_up: record.runners_up.into_iter().map(effort).collect(),
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct TrainingPaceZoneDto {
    pub key: String,
    pub fast_sec_km: f64,
    pub slow_sec_km: f64,
}

#[derive(Debug, Clone)]
pub struct TrainingZonesDto {
    pub power: Option<f64>,
    pub source: String,
    pub zones: Vec<TrainingPaceZoneDto>,
}

impl From<TrainingZones> for TrainingZonesDto {
    fn from(value: TrainingZones) -> Self {
        Self {
            power: value.power,
            source: value.source,
            zones: value
                .zones
                .into_iter()
                .map(|zone| TrainingPaceZoneDto {
                    key: zone.key.to_string(),
                    fast_sec_km: zone.fast_sec_km,
                    slow_sec_km: zone.slow_sec_km,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct LoadStatePointDto {
    pub date: String,
    pub fitness: Option<f64>,
    pub fatigue: Option<f64>,
    pub form: Option<f64>,
}

impl From<LoadStatePoint> for LoadStatePointDto {
    fn from(value: LoadStatePoint) -> Self {
        Self {
            date: value.date,
            fitness: value.fitness,
            fatigue: value.fatigue,
            form: value.form,
        }
    }
}

#[derive(Debug, Clone)]
pub struct PeriodBucketDto {
    pub start: String,
    pub end: String,
    pub distance_meters: f64,
    pub moving_seconds: i64,
}

#[derive(Debug, Clone)]
pub struct PeriodStatsDto {
    /// `week` / `month` / `year` / `all`。
    pub period: String,
    pub start: String,
    pub end: String,
    /// `day` / `month` / `year`。
    pub granularity: String,
    pub has_previous: bool,
    pub has_next: bool,
    pub workouts: i64,
    pub distance_meters: f64,
    pub moving_seconds: i64,
    pub avg_pace_sec_per_km: Option<f64>,
    pub training_load: Option<f64>,
    pub avg_hr: Option<f64>,
    pub current_power: Option<f64>,
    pub buckets: Vec<PeriodBucketDto>,
}

impl From<PeriodStats> for PeriodStatsDto {
    fn from(value: PeriodStats) -> Self {
        Self {
            period: value.period,
            start: value.start,
            end: value.end,
            granularity: value.granularity,
            has_previous: value.has_previous,
            has_next: value.has_next,
            workouts: value.workouts,
            distance_meters: value.distance_meters,
            moving_seconds: value.moving_seconds,
            avg_pace_sec_per_km: value.avg_pace_sec_per_km,
            training_load: value.training_load,
            avg_hr: value.avg_hr,
            current_power: value.current_power,
            buckets: value
                .buckets
                .into_iter()
                .map(|bucket| PeriodBucketDto {
                    start: bucket.start,
                    end: bucket.end,
                    distance_meters: bucket.distance_meters,
                    moving_seconds: bucket.moving_seconds,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct WorkoutMonthSummaryDto {
    pub month: String,
    pub workouts: i64,
    pub distance_meters: f64,
}

impl From<WorkoutMonthSummary> for WorkoutMonthSummaryDto {
    fn from(value: WorkoutMonthSummary) -> Self {
        Self {
            month: value.month,
            workouts: value.workouts,
            distance_meters: value.distance_meters,
        }
    }
}

#[derive(Debug, Clone)]
pub struct TechnicalZoneStatsDto {
    pub key: String,
    pub workouts: i64,
    pub cadence_spm: Option<f64>,
    pub stride_cm: Option<f64>,
    pub ground_contact_ms: Option<f64>,
    pub vertical_oscillation_mm: Option<f64>,
    pub vertical_ratio_pct: Option<f64>,
    pub flight_time_ms: Option<f64>,
    pub contact_flight_ratio: Option<f64>,
    pub ground_contact_balance_left_pct: Option<f64>,
    pub ground_contact_balance_right_pct: Option<f64>,
}

#[derive(Debug, Clone)]
pub struct TechnicalStatsDto {
    pub window_days: i64,
    pub power: Option<f64>,
    pub source: String,
    pub zones: Vec<TechnicalZoneStatsDto>,
}

impl From<TechnicalStats> for TechnicalStatsDto {
    fn from(value: TechnicalStats) -> Self {
        Self {
            window_days: value.window_days,
            power: value.power,
            source: value.source,
            zones: value
                .zones
                .into_iter()
                .map(|zone| TechnicalZoneStatsDto {
                    key: zone.key,
                    workouts: zone.workouts,
                    cadence_spm: zone.cadence_spm,
                    stride_cm: zone.stride_cm,
                    ground_contact_ms: zone.ground_contact_ms,
                    vertical_oscillation_mm: zone.vertical_oscillation_mm,
                    vertical_ratio_pct: zone.vertical_ratio_pct,
                    flight_time_ms: zone.flight_time_ms,
                    contact_flight_ratio: zone.contact_flight_ratio,
                    ground_contact_balance_left_pct: zone.ground_contact_balance_left_pct,
                    ground_contact_balance_right_pct: zone.ground_contact_balance_right_pct,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct SleepSummaryDayDto {
    pub date: String,
    pub duration_minutes: i64,
    pub bedtime_minutes: i64,
    pub wake_minutes: i64,
}

#[derive(Debug, Clone)]
pub struct SleepSummaryDto {
    pub window_days: i64,
    pub nights: i64,
    pub average_duration_minutes: Option<f64>,
    pub average_bedtime_minutes: Option<f64>,
    pub average_wake_minutes: Option<f64>,
    pub regularity_score: Option<f64>,
    pub days: Vec<SleepSummaryDayDto>,
}

impl From<SleepSummary> for SleepSummaryDto {
    fn from(value: SleepSummary) -> Self {
        Self {
            window_days: value.window_days,
            nights: value.nights,
            average_duration_minutes: value.average_duration_minutes,
            average_bedtime_minutes: value.average_bedtime_minutes,
            average_wake_minutes: value.average_wake_minutes,
            regularity_score: value.regularity_score,
            days: value
                .days
                .into_iter()
                .map(|day| SleepSummaryDayDto {
                    date: day.date,
                    duration_minutes: day.duration_minutes,
                    bedtime_minutes: day.bedtime_minutes,
                    wake_minutes: day.wake_minutes,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone)]
pub struct ThresholdReadingDto {
    pub date: String,
    pub value: f64,
}

impl From<ThresholdReading> for ThresholdReadingDto {
    fn from(value: ThresholdReading) -> Self {
        Self {
            date: value.date,
            value: value.value,
        }
    }
}

#[derive(Debug, Clone)]
pub struct LactateThresholdDto {
    pub hr: Option<ThresholdReadingDto>,
    pub pace: Option<ThresholdReadingDto>,
}

impl From<LactateThreshold> for LactateThresholdDto {
    fn from(value: LactateThreshold) -> Self {
        Self {
            hr: value.hr.map(ThresholdReadingDto::from),
            pace: value.pace.map(ThresholdReadingDto::from),
        }
    }
}

/// 现有课表（今天起 `days` 天）的书写格式 JSON。
#[flutter_rust_bridge::frb(sync)]
pub fn plan_document_json(days: i64) -> Result<String> {
    core()?.plan_document_json(days).map_err(to_anyhow)
}

/// 手表上按账本发过去的训练与生效计划的对照 JSON。
#[flutter_rust_bridge::frb(sync)]
pub fn plan_overview_json() -> Result<String> {
    core()?.plan_overview_json().map_err(to_anyhow)
}

/// 只校验计划，不写库。返回 `PlanCheck` JSON。
#[flutter_rust_bridge::frb(sync)]
pub fn plan_check_json(document: String) -> Result<String> {
    core()?.plan_check_json(&document).map_err(to_anyhow)
}

/// 发布前逐日对比。不存草稿、不写库。
#[flutter_rust_bridge::frb(sync)]
pub fn plan_preview_json(document: String) -> Result<String> {
    core()?.plan_preview_json(&document).map_err(to_anyhow)
}

/// 校验并保存草稿；有阻断级问题时 `draftId` 为空。
pub fn plan_save_draft_json(document: String) -> Result<String> {
    core()?.plan_save_draft_json(&document).map_err(to_anyhow)
}

/// 把草稿推送到 Zepp；联网，必须由 FRB 放到后台 worker。
pub fn plan_publish_json(draft_id: String, confirm_clear: bool) -> Result<String> {
    core()?
        .plan_publish_json(&draft_id, confirm_clear)
        .map_err(to_anyhow)
}

/// 清空今天起 ZeppBridge 推送的全部课表；联网，必须由 FRB 放到后台 worker。
pub fn plan_clear_json(confirm_clear: bool) -> Result<String> {
    core()?.plan_clear_json(confirm_clear).map_err(to_anyhow)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp_dir() -> std::path::PathBuf {
        let path =
            std::env::temp_dir().join(format!("pacebridge-bridge-test-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&path);
        std::fs::create_dir_all(&path).unwrap();
        path
    }

    #[test]
    fn opens_an_empty_library_and_materializes_analytics() {
        let dir = temp_dir();
        let opened = open(dir.to_string_lossy().to_string()).unwrap();
        assert_eq!(
            opened.schema_version,
            zeppbridge_app::CURRENT_SCHEMA_VERSION
        );
        assert!(!opened.analytics_ready);

        let summary = metric_summary(30).unwrap();
        assert_eq!(summary.workouts, 0);
        assert_eq!(summary.distance_meters, 0.0);

        assert!(
            sync_official(30).is_err(),
            "a fresh library has no official authorization"
        );

        assert_eq!(recompute_analytics(30).unwrap(), 0);
        assert!(info().unwrap().analytics_ready);
        assert_eq!(load_distribution(30).unwrap().len(), 30);
        assert_eq!(recovery_days(30).unwrap().len(), 30);
        assert!(recent_workouts(3).unwrap().is_empty());

        let document = plan_document_json(28).unwrap();
        assert!(plan_check_json(document.clone())
            .unwrap()
            .contains("\"issues\":[]"));
        assert!(plan_preview_json(document).unwrap().contains("\"days\":["));
        assert!(plan_overview_json().unwrap().contains("\"planned\":[]"));

        let _ = std::fs::remove_dir_all(&dir);
    }
}
