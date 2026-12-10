//! 训练分析的落库与查询。
//!
//! 纯算法在 `crate::analytics`；这里负责取数、物化、回放和给 App 的查询门面。
//! 页面只读 `daily_performance` / `workout_analytics`，不扫描逐秒采样。

use super::*;

use crate::analytics::{
    current_power, display_load, instant_power, pace_zone_index, personal_baseline,
    power_qualified, power_quality_factor, recovery, stats_buckets, stats_has_next,
    stats_has_previous, stats_range, trimp, AthleteThresholds, Confidence, DatedPower,
    PowerSurface, RecoveryInput, StatsPeriod, TrainingSample, MAX_SAMPLE_GAP_SECONDS,
    PERFORMANCE_EVIDENCE_DISTANCES_M, PERFORMANCE_WINDOW_DAYS, POWER_ANCHOR_CENTER_HALF_LIFE_DAYS,
    POWER_ANCHOR_CENTER_WINDOW_DAYS, POWER_ANCHOR_MIN_RUNS, POWER_ANCHOR_SCALE_MAX,
    POWER_ANCHOR_SCALE_MIN, RECOVERY_SIGMA_FLOOR_HRV_MS, RECOVERY_SIGMA_FLOOR_RHR_BPM,
    RECOVERY_SIGMA_FLOOR_SLEEP_MINUTES,
};

use super::performance::{composite_power, select_best_efforts, PerformanceEffort};

use chrono::{Duration, Local, NaiveDate};

use serde::Serialize;

use std::collections::{BTreeMap, HashMap, HashSet};

/// 分析结果的结构版本。算法或参数变化时往前走一格，触发一次全量回放。
pub const ANALYTICS_REVISION: &str = "pacebridge-analytics-2026-12-v7-kinematics-calibrated";

const ANALYTICS_META_KEY: &str = "analytics_revision";
const RECOVERY_BASELINE_DAYS: i64 = 28;
const TRAINING_STATE_WINDOW_DAYS: i64 = 14;
const TRAINING_STATE_MIN_OBSERVED_DAYS: usize = 10;

/// 日常增量重算的窗口。
pub const DEFAULT_ANALYTICS_DAYS: i64 = 180;

/// 第一次生成分析时回填多久。当前跑力需要 42 天历史，恢复需要 28 天；
/// 两年足够，且不会让老库第一次打开等太久。
const BACKFILL_ANALYTICS_DAYS: i64 = 730;

const RUN_TYPES_SQL: &str = "'run', 'trail_running', 'treadmill'";

/// 一次窗口查询的五个核心指标 + 上一周期同长度窗口的对照。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MetricSummary {
    pub window_days: i64,
    /// 心率跑力（锚定后的即时跑力的 42 天滚动值）。
    pub current_power: Option<f64>,
    pub previous_power: Option<f64>,
    pub distance_meters: f64,
    pub previous_distance_meters: f64,
    pub avg_pace_sec_per_km: Option<f64>,
    pub previous_avg_pace_sec_per_km: Option<f64>,
    pub training_load: Option<f64>,
    pub previous_training_load: Option<f64>,
    /// 周均训练负荷：窗口内日均原始 Banister TRIMP 换算的周均值，不封顶。
    pub training_load_score: Option<u32>,
    pub previous_training_load_score: Option<u32>,
    pub recovery_ratio: Option<f64>,
    pub previous_recovery_ratio: Option<f64>,
    pub workouts: i64,
    pub previous_workouts: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TrendPoint {
    pub date: String,
    pub value: f64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LoadDay {
    pub date: String,
    pub trimp: Option<f64>,
    /// 当日原始 TRIMP 取整，与周均、周期汇总同一口径。
    pub display_load: Option<u32>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RecoveryDay {
    pub date: String,
    pub recovery_score: Option<i64>,
    pub fully_recovered: Option<bool>,
}

/// 单次训练的即时跑力结果。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutPower {
    pub instant_power: Option<f64>,
    pub gap_pace_sec_km: Option<f64>,
    pub aerobic_efficiency: Option<f64>,
    pub stable_seconds: i64,
    /// `high` / `medium` / `low`。
    pub confidence: String,
}

impl Default for WorkoutPower {
    fn default() -> Self {
        Self {
            instant_power: None,
            gap_pace_sec_km: None,
            aerobic_efficiency: None,
            stable_seconds: 0,
            confidence: "low".into(),
        }
    }
}

/// 一天的体能 / 疲劳 / 状况（Banister 脉冲响应）。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LoadStatePoint {
    pub date: String,
    pub fitness: Option<f64>,
    pub fatigue: Option<f64>,
    pub form: Option<f64>,
}

/// 统计页图表里的一个桶。`start` / `end` 是本地日期，含两端。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PeriodBucket {
    pub start: String,
    pub end: String,
    pub distance_meters: f64,
    pub moving_seconds: i64,
}

/// 自然周 / 月 / 年 / 全部的汇总。只统计跑步（含越野、跑步机）。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PeriodStats {
    /// 请求的周期：`week` / `month` / `year` / `all`。
    pub period: String,
    pub start: String,
    pub end: String,
    /// 图表聚合粒度：`day` / `month` / `year`。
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
    pub buckets: Vec<PeriodBucket>,
}

/// 训练记录按月汇总，列表页的月份标题用。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutMonthSummary {
    /// `YYYY-MM`，本机时区。
    pub month: String,
    pub workouts: i64,
    pub distance_meters: f64,
}

/// 一个配速区间里的跑步技术指标均值。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TechnicalZoneStats {
    /// 与训练配速区间同一套键：`easy` … `repetition`。
    pub key: String,
    pub workouts: i64,
    pub cadence_spm: Option<f64>,
    pub stride_cm: Option<f64>,
    pub ground_contact_ms: Option<f64>,
    pub vertical_oscillation_mm: Option<f64>,
    /// 垂直步幅比 = 垂直振幅 ÷ 步幅 × 100%。
    pub vertical_ratio_pct: Option<f64>,
    /// 由平均单步时间（60000/步频）减平均触地时间推得；样本不足或超出可信
    /// 范围时为空。
    pub flight_time_ms: Option<f64>,
    /// 腾空时间 ÷ 触地时间，无量纲。
    pub contact_flight_ratio: Option<f64>,
    /// 当前样本没有左右触地平衡，保留为空而不是默认 50:50。
    pub ground_contact_balance_left_pct: Option<f64>,
    pub ground_contact_balance_right_pct: Option<f64>,
}

/// 按配速区间汇总的跑步技术指标。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TechnicalStats {
    pub window_days: i64,
    pub power: Option<f64>,
    /// `current` 或 `race`，与配速区间来源一致。
    pub source: String,
    pub zones: Vec<TechnicalZoneStats>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SleepSummaryDay {
    pub date: String,
    pub duration_minutes: i64,
    /// 本机时区，自午夜起算的分钟数。
    pub bedtime_minutes: i64,
    pub wake_minutes: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SleepSummary {
    pub window_days: i64,
    pub nights: i64,
    pub average_duration_minutes: Option<f64>,
    pub average_bedtime_minutes: Option<f64>,
    pub average_wake_minutes: Option<f64>,
    pub regularity_score: Option<f64>,
    pub days: Vec<SleepSummaryDay>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ThresholdReading {
    pub date: String,
    pub value: f64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LactateThreshold {
    pub hr: Option<ThresholdReading>,
    /// 每公里秒数。
    pub pace: Option<ThresholdReading>,
}

#[derive(Debug, Clone, Default)]
struct WindowStats {
    workouts: i64,
    distance_m: f64,
    moving_seconds: f64,
    current_power: Option<f64>,
    trimp_total: Option<f64>,
    recovery_ratio: Option<f64>,
}

#[derive(Debug, Clone)]
struct AnalyticalWorkout {
    workout_id: String,
    day: String,
    kind: String,
    start_time: String,
    duration_seconds: Option<i64>,
    distance_m: Option<f64>,
    avg_hr: Option<f64>,
}

impl Database {
    /// 当前库里分析结果的结构版本。
    pub fn analytics_revision(&self) -> Result<Option<String>> {
        self.get_app_meta(ANALYTICS_META_KEY)
    }

    /// 结构版本是否与代码一致。
    pub fn analytics_ready(&self) -> Result<bool> {
        Ok(self.analytics_revision()?.as_deref() == Some(ANALYTICS_REVISION))
    }

    /// 重算最近 `window_days` 天的分析结果。第一次调用会回填两年。
    ///
    /// 返回本次实际分析的训练条数。函数不处理事务边界：调用方应在同步完成后、
    /// 持有写锁时调用；内部按训练逐条 upsert，重复调用是幂等的。
    ///
    /// 即时跑力分两步落库：先算未锚定的曲线值，等全窗口的锚定中心齐了再由
    /// [`Self::anchor_instant_powers`] 写入最终值，逐条更新幂等。
    pub fn recompute_analytics(&self, window_days: i64) -> Result<usize> {
        let first_run = !self.analytics_ready()?;
        let days = if first_run {
            BACKFILL_ANALYTICS_DAYS
        } else {
            window_days.clamp(1, 3650)
        };
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);

        let thresholds = self.analytics_thresholds()?;
        let resting_metrics = self.daily_metrics_map(start - Duration::days(30), today)?;
        let workouts = self.analytics_workouts(start, today)?;
        let mut trimp_by_day: BTreeMap<String, Vec<Option<f64>>> = BTreeMap::new();
        // 够格的训练先记下未锚定的即时跑力；锚定要用全窗口的成绩证据，
        // 所以等循环结束统一算。
        let mut raw_powers: Vec<(String, NaiveDate, PowerSurface, f64)> = Vec::new();

        for workout in &workouts {
            let samples = self.analytics_samples(&workout.workout_id, &workout.start_time)?;
            let workout_day = NaiveDate::parse_from_str(&workout.day, "%Y-%m-%d").ok();
            let day_thresholds = thresholds.map(|base| match workout_day {
                Some(day) => thresholds_for_day(base, day, &resting_metrics),
                None => base,
            });
            let power = if PowerSurface::from_workout_kind(&workout.kind).is_some() {
                day_thresholds.map(|thresholds| instant_power(&samples, thresholds))
            } else {
                None
            };
            let trimp_value = day_thresholds.and_then(|thresholds| {
                trimp(
                    workout.duration_seconds?,
                    workout.avg_hr,
                    &samples,
                    thresholds,
                )
            });
            trimp_by_day
                .entry(workout.day.clone())
                .or_default()
                .push(trimp_value);

            let qualified_raw = power
                .as_ref()
                .filter(|power| {
                    power_qualified(power, workout.duration_seconds, workout.distance_m)
                })
                .and_then(|power| power.power);
            let (gap_pace, efficiency, stable_seconds, confidence) = match &power {
                Some(power) => (
                    power.gap_pace_sec_km,
                    power.aerobic_efficiency,
                    power.stable_seconds,
                    power.confidence.as_str(),
                ),
                None => (None, None, 0, "low"),
            };
            // instant_power 先落空值，锚定后再回填。
            self.conn.execute(
                "INSERT INTO workout_analytics
                    (workout_id, instant_power, gap_pace_sec_km, aerobic_efficiency, trimp,
                     stable_seconds, confidence, analysis_rev, computed_at)
                 VALUES (?1, NULL, ?2, ?3, ?4, ?5, ?6, ?7, ?8)
                 ON CONFLICT(workout_id) DO UPDATE SET
                    instant_power = NULL,
                    gap_pace_sec_km = excluded.gap_pace_sec_km,
                    aerobic_efficiency = excluded.aerobic_efficiency,
                    trimp = excluded.trimp,
                    stable_seconds = excluded.stable_seconds,
                    confidence = excluded.confidence,
                    analysis_rev = excluded.analysis_rev,
                    computed_at = excluded.computed_at",
                params![
                    workout.workout_id,
                    gap_pace,
                    efficiency,
                    trimp_value,
                    stable_seconds,
                    confidence,
                    ANALYTICS_REVISION,
                    Utc::now().to_rfc3339(),
                ],
            )?;
            if let Some(surface) = PowerSurface::from_workout_kind(&workout.kind) {
                if let Some(raw) = qualified_raw {
                    if let Ok(day) = NaiveDate::parse_from_str(&workout.day, "%Y-%m-%d") {
                        raw_powers.push((workout.workout_id.clone(), day, surface, raw));
                    }
                }
            }
        }

        self.anchor_instant_powers(start, today, &raw_powers)?;
        self.recompute_daily_performance(start, today, &trimp_by_day)?;
        self.set_app_meta(ANALYTICS_META_KEY, ANALYTICS_REVISION)?;
        Ok(workouts.len())
    }

    /// 把心率即时跑力锚定到运动员自己的成绩水平。
    ///
    /// `p_raw` 来自 POWER_CURVE，是一条没有个人刻度的曲线。逐天拿「截至当天
    /// 的成绩跑力」（[`composite_power`]）除以近 60 天同面训练的加权中位，
    /// 得到缩放系数，让每条即时跑力都落在成绩跑力的刻度上：日常心率-配速
    /// 关系保持不变时数值贴近成绩跑力，状态起伏时围绕它波动。当天没有成绩
    /// 证据或同面样本不足时缩放为 1，保持原值；跑步机和户外两类中心分开估，
    /// 一类不足时退回合并中心。
    fn anchor_instant_powers(
        &self,
        start: NaiveDate,
        end: NaiveDate,
        raw_powers: &[(String, NaiveDate, PowerSurface, f64)],
    ) -> Result<()> {
        if raw_powers.is_empty() {
            return Ok(());
        }
        let efforts = self.efforts_between(
            start - Duration::days(PERFORMANCE_WINDOW_DAYS),
            end,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?;
        let efforts: Vec<(NaiveDate, &PerformanceEffort)> = efforts
            .iter()
            .filter_map(|effort| {
                NaiveDate::parse_from_str(&effort.date, "%Y-%m-%d")
                    .ok()
                    .map(|date| (date, effort))
            })
            .collect();
        let mut outdoor: Vec<(NaiveDate, f64)> = Vec::new();
        let mut treadmill: Vec<(NaiveDate, f64)> = Vec::new();
        for (_, day, surface, raw) in raw_powers {
            match surface {
                PowerSurface::Outdoor => outdoor.push((*day, *raw)),
                PowerSurface::Treadmill => treadmill.push((*day, *raw)),
            }
        }

        let mut scales: HashMap<NaiveDate, (f64, f64)> = HashMap::new();
        let mut day = start;
        while day <= end {
            let anchor = anchor_power(&efforts, day);
            let outdoor_scale = anchor_scale(
                anchor,
                anchor_center(&outdoor, &[], day),
                anchor_center(&outdoor, &treadmill, day),
            );
            let treadmill_scale = anchor_scale(
                anchor,
                anchor_center(&treadmill, &[], day),
                anchor_center(&outdoor, &treadmill, day),
            );
            scales.insert(day, (outdoor_scale, treadmill_scale));
            day += Duration::days(1);
        }

        for (workout_id, day, surface, raw) in raw_powers {
            let scale = scales
                .get(day)
                .map(|(outdoor, treadmill)| match surface {
                    PowerSurface::Outdoor => *outdoor,
                    PowerSurface::Treadmill => *treadmill,
                })
                .unwrap_or(1.0);
            self.conn.execute(
                "UPDATE workout_analytics SET instant_power = ?1 WHERE workout_id = ?2",
                params![round1(raw * scale), workout_id],
            )?;
        }
        Ok(())
    }

    /// 最近一个窗口的五个指标。
    pub fn metric_summary(&self, window_days: i64) -> Result<MetricSummary> {
        self.metric_summary_to(window_days, Local::now().date_naive(), false)
    }

    pub fn running_metric_summary_ending(
        &self,
        window_days: i64,
        end: NaiveDate,
    ) -> Result<MetricSummary> {
        self.metric_summary_to(window_days, end, true)
    }

    fn metric_summary_to(
        &self,
        window_days: i64,
        end: NaiveDate,
        running_load_only: bool,
    ) -> Result<MetricSummary> {
        let days = window_days.clamp(1, 3650);
        let start = end - Duration::days(days - 1);
        let previous_start = start - Duration::days(days);
        let previous_end = start - Duration::days(1);

        let current = self.window_stats(start, end, running_load_only)?;
        let previous = self.window_stats(previous_start, previous_end, running_load_only)?;
        Ok(MetricSummary {
            window_days: days,
            current_power: current.current_power,
            previous_power: previous.current_power,
            distance_meters: round1(current.distance_m),
            previous_distance_meters: round1(previous.distance_m),
            avg_pace_sec_per_km: pace(current.moving_seconds, current.distance_m),
            previous_avg_pace_sec_per_km: pace(previous.moving_seconds, previous.distance_m),
            training_load: current.trimp_total.map(round1),
            previous_training_load: previous.trimp_total.map(round1),
            training_load_score: current.trimp_total.map(|value| weekly_score(value, days)),
            previous_training_load_score: previous
                .trimp_total
                .map(|value| weekly_score(value, days)),
            recovery_ratio: current.recovery_ratio,
            previous_recovery_ratio: previous.recovery_ratio,
            workouts: current.workouts,
            previous_workouts: previous.workouts,
        })
    }

    /// 单指标逐日趋势。
    ///
    /// `metric` 接受 `power` / `distance` / `pace` / `load` / `recovery`。
    pub fn metric_trend(&self, metric: &str, window_days: i64) -> Result<Vec<TrendPoint>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let start_text = start.to_string();
        let end_text = today.to_string();

        let mut points = Vec::new();
        match metric {
            "power" => {
                let mut statement = self.conn.prepare(
                    "SELECT date, current_power FROM daily_performance
                     WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL
                     ORDER BY date",
                )?;
                let rows = statement.query_map(params![start_text, end_text], |row| {
                    Ok(TrendPoint {
                        date: row.get(0)?,
                        value: row.get(1)?,
                    })
                })?;
                points.extend(rows.collect::<std::result::Result<Vec<_>, _>>()?);
            }
            "performance_power" => {
                points.extend(self.performance_power_trend(days)?);
            }
            "load" => {
                let mut statement = self.conn.prepare(
                    "SELECT date, trimp_total FROM daily_performance
                     WHERE date BETWEEN ?1 AND ?2 AND trimp_total IS NOT NULL
                     ORDER BY date",
                )?;
                let rows = statement.query_map(params![start_text, end_text], |row| {
                    Ok(TrendPoint {
                        date: row.get(0)?,
                        value: row.get(1)?,
                    })
                })?;
                points.extend(rows.collect::<std::result::Result<Vec<_>, _>>()?);
            }
            "recovery" => {
                let mut statement = self.conn.prepare(
                    "SELECT date, recovery_score FROM daily_performance
                     WHERE date BETWEEN ?1 AND ?2 AND recovery_score IS NOT NULL
                     ORDER BY date",
                )?;
                let rows = statement.query_map(params![start_text, end_text], |row| {
                    Ok(TrendPoint {
                        date: row.get(0)?,
                        value: row.get(1)?,
                    })
                })?;
                points.extend(rows.collect::<std::result::Result<Vec<_>, _>>()?);
            }
            "distance" => {
                let mut statement = self.conn.prepare(&format!(
                    "SELECT date(start_time, 'localtime') AS day, SUM(distance_meters)
                     FROM workouts_visible
                     WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                       AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
                     GROUP BY day ORDER BY day"
                ))?;
                let rows = statement.query_map(params![start_text, end_text], |row| {
                    let date: String = row.get(0)?;
                    let value: Option<f64> = row.get(1)?;
                    Ok(value.map(|value| TrendPoint {
                        date,
                        value: round1(value),
                    }))
                })?;
                let values = rows.collect::<std::result::Result<Vec<_>, _>>()?;
                points.extend(values.into_iter().flatten());
            }
            "pace" => {
                let mut statement = self.conn.prepare(&format!(
                    "SELECT date(start_time, 'localtime') AS day,
                            SUM(COALESCE(NULLIF(moving_seconds, 0),
                                CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER))),
                            SUM(distance_meters)
                     FROM workouts_visible
                     WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                       AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
                     GROUP BY day ORDER BY day"
                ))?;
                let rows = statement.query_map(params![start_text, end_text], |row| {
                    let date: String = row.get(0)?;
                    let seconds: Option<f64> = row.get(1)?;
                    let distance: Option<f64> = row.get(2)?;
                    Ok(match (seconds, distance) {
                        (Some(seconds), Some(distance)) if distance > 0.0 => Some(TrendPoint {
                            date,
                            value: round1(seconds * 1000.0 / distance),
                        }),
                        _ => None,
                    })
                })?;
                let values = rows.collect::<std::result::Result<Vec<_>, _>>()?;
                points.extend(values.into_iter().flatten());
            }
            other => {
                return Err(ZeppBridgeError::ConfigError(format!(
                    "未知的分析指标: {other}"
                )));
            }
        }
        points.sort_by(|left, right| left.date.cmp(&right.date));
        Ok(points)
    }

    /// 每日训练负荷，供堆叠柱状图使用。
    pub fn load_distribution(&self, window_days: i64) -> Result<Vec<LoadDay>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let mut statement = self.conn.prepare(
            "SELECT date, trimp_total FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 ORDER BY date",
        )?;
        let rows = statement.query_map(params![start.to_string(), today.to_string()], |row| {
            let trimp: Option<f64> = row.get(1)?;
            Ok(LoadDay {
                date: row.get(0)?,
                trimp,
                display_load: trimp.map(display_load),
            })
        })?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    /// 每日恢复分。
    pub fn recovery_days(&self, window_days: i64) -> Result<Vec<RecoveryDay>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        self.recovery_days_between(start, today)
    }

    pub fn recovery_days_between(
        &self,
        start: NaiveDate,
        end: NaiveDate,
    ) -> Result<Vec<RecoveryDay>> {
        let mut statement = self.conn.prepare(
            "SELECT date, recovery_score, fully_recovered FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 ORDER BY date",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            let recovered: Option<i64> = row.get(2)?;
            Ok(RecoveryDay {
                date: row.get(0)?,
                recovery_score: row.get(1)?,
                fully_recovered: recovered.map(|value| value == 1),
            })
        })?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    /// 单次训练的即时跑力。训练不存在或被隐藏时返回 `None`。
    pub fn workout_power(&self, workout_id: &str) -> Result<Option<WorkoutPower>> {
        let power = self
            .conn
            .query_row(
                "SELECT instant_power, gap_pace_sec_km, aerobic_efficiency, stable_seconds,
                        confidence
                 FROM workout_analytics
                 WHERE workout_id = ?1
                   AND EXISTS (
                       SELECT 1 FROM workouts_visible w WHERE w.workout_id = ?1
                   )",
                [workout_id],
                |row| {
                    Ok(WorkoutPower {
                        instant_power: row.get(0)?,
                        gap_pace_sec_km: row.get(1)?,
                        aerobic_efficiency: row.get(2)?,
                        stable_seconds: row.get(3)?,
                        confidence: row.get(4)?,
                    })
                },
            )
            .optional()?;
        Ok(power)
    }

    /// 逐日的体能 / 疲劳 / 状况。
    pub fn load_state(&self, window_days: i64) -> Result<Vec<LoadStatePoint>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let mut statement = self.conn.prepare(
            "SELECT date, CASE WHEN form IS NOT NULL THEN fitness END,
                          CASE WHEN form IS NOT NULL THEN fatigue END, form
             FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND analysis_rev=?3 ORDER BY date",
        )?;
        let rows = statement.query_map(
            params![start.to_string(), today.to_string(), ANALYTICS_REVISION],
            |row| {
                Ok(LoadStatePoint {
                    date: row.get(0)?,
                    fitness: row.get(1)?,
                    fatigue: row.get(2)?,
                    form: row.get(3)?,
                })
            },
        )?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    /// 自然周 / 月 / 年 / 全部的跑步汇总。
    ///
    /// `offset` 以所选周期为单位前后移动；`all` 忽略它，从库里最早一条跑步
    /// 开始算到本机今天。
    pub fn period_stats(&self, period: &str, offset: i64) -> Result<PeriodStats> {
        self.sport_period_stats(period, offset, "running")
    }

    pub fn sport_period_stats(
        &self,
        period: &str,
        offset: i64,
        sport: &str,
    ) -> Result<PeriodStats> {
        let period = StatsPeriod::parse(period)
            .ok_or_else(|| ZeppBridgeError::ConfigError(format!("未知的统计周期: {period}")))?;
        let today = Local::now().date_naive();
        let effective_type = "COALESCE(workout_type_override, workout_type)";
        let filter = format!("(:sport = 'all' OR (:sport = 'running' AND {effective_type} IN ({RUN_TYPES_SQL})) OR (:sport <> 'running' AND {effective_type} = :sport))");
        let earliest: Option<String> = self.conn.query_row(
            &format!("SELECT date(start_time, 'localtime') FROM workouts_visible WHERE {filter} ORDER BY start_time LIMIT 1"),
            rusqlite::named_params! { ":sport": sport },
            |row| row.get::<_, Option<String>>(0),
        ).optional()?.flatten();
        let earliest =
            earliest.and_then(|value| NaiveDate::parse_from_str(&value, "%Y-%m-%d").ok());
        let range = stats_range(period, offset, today, earliest);
        let bucket_ranges = stats_buckets(range);
        let mut buckets = vec![(0.0_f64, 0_i64); bucket_ranges.len()];
        let mut workouts = 0i64;
        let mut distance = 0.0_f64;
        let mut moving = 0_i64;
        let mut hr_weighted = 0.0_f64;
        let mut hr_seconds = 0_i64;
        let mut hr_sum = 0.0_f64;
        let mut hr_count = 0_i64;

        let (start, end) = (range.start.to_string(), range.end.to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&start, &end);
        let mut statement = self.conn.prepare(&format!(
            "SELECT date(start_time, 'localtime'), distance_meters,
                    COALESCE(NULLIF(moving_seconds, 0),
                        CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER)),
                    avg_hr
             FROM workouts_visible
             WHERE start_time >= :lower AND start_time < :upper
               AND date(start_time, 'localtime') BETWEEN :start AND :end AND {filter}"
        ))?;
        let rows = statement.query_map(
            rusqlite::named_params! {
                ":lower": lower, ":upper": upper, ":start": start, ":end": end, ":sport": sport,
            },
            |row| {
                Ok((
                    row.get::<_, String>(0)?,
                    row.get::<_, Option<f64>>(1)?,
                    row.get::<_, Option<i64>>(2)?,
                    row.get::<_, Option<i32>>(3)?,
                ))
            },
        )?;
        for row in rows {
            let (day, distance_m, seconds, avg_hr) = row?;
            let Ok(day) = NaiveDate::parse_from_str(&day, "%Y-%m-%d") else {
                continue;
            };
            let distance_m = distance_m.unwrap_or(0.0).max(0.0);
            let seconds = seconds.unwrap_or(0).max(0);
            workouts += 1;
            distance += distance_m;
            moving += seconds;
            if let Some(avg_hr) = avg_hr.filter(|value| *value > 0) {
                let avg_hr = f64::from(avg_hr);
                hr_sum += avg_hr;
                hr_count += 1;
                if seconds > 0 {
                    hr_weighted += avg_hr * seconds as f64;
                    hr_seconds += seconds;
                }
            }
            if let Some(index) = bucket_ranges
                .iter()
                .position(|bucket| day >= bucket.start && day <= bucket.end)
            {
                buckets[index].0 += distance_m;
                buckets[index].1 += seconds;
            }
        }

        // 只汇总跑步的 TRIMP：同一天的骑行、力量也会进 daily_performance，
        // 但统计页的距离、次数都只算跑步，负荷的口径要和它们一致。
        let (training_load, current_power) = if sport == "running" {
            let training_load = self.running_trimp_between(&start, &end)?;
            let current_power: Option<f64> = self
                .conn
                .query_row(
                    "SELECT current_power FROM daily_performance
                 WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                    params![start, end],
                    |row| row.get(0),
                )
                .optional()?;
            (training_load, current_power)
        } else {
            (None, None)
        };
        let avg_hr = if hr_seconds > 0 {
            Some(round1(hr_weighted / hr_seconds as f64))
        } else if hr_count > 0 {
            Some(round1(hr_sum / hr_count as f64))
        } else {
            None
        };

        Ok(PeriodStats {
            period: period.as_str().to_string(),
            start,
            end,
            granularity: range.bucket.as_str().to_string(),
            has_previous: stats_has_previous(period, offset, today, earliest),
            has_next: stats_has_next(period, offset, today, earliest),
            workouts,
            distance_meters: round1(distance),
            moving_seconds: moving,
            avg_pace_sec_per_km: if sport == "all" {
                None
            } else {
                pace(moving as f64, distance)
            },
            training_load: training_load.map(round1),
            avg_hr,
            current_power,
            buckets: bucket_ranges
                .into_iter()
                .zip(buckets)
                .map(|(range, (distance, seconds))| PeriodBucket {
                    start: range.start.to_string(),
                    end: range.end.to_string(),
                    distance_meters: round1(distance),
                    moving_seconds: seconds,
                })
                .collect(),
        })
    }

    /// 训练记录按本机月份汇总，列表页的月份标题用。
    pub fn workout_months(&self) -> Result<Vec<WorkoutMonthSummary>> {
        let mut statement = self.conn.prepare(
            "SELECT substr(date(start_time, 'localtime'), 1, 7) AS month,
                    COUNT(*),
                    COALESCE(SUM(distance_meters), 0)
             FROM workouts_visible
             GROUP BY month
             ORDER BY month DESC",
        )?;
        let rows = statement.query_map([], |row| {
            Ok(WorkoutMonthSummary {
                month: row.get(0)?,
                workouts: row.get(1)?,
                distance_meters: round1(row.get(2)?),
            })
        })?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    /// 最近 `window_days` 天按配速区间汇总的跑步技术指标。
    ///
    /// 步频 / 步幅优先用运动汇总；触地时间、垂直振幅等没有汇总列，按逐点
    /// 样本自身的配速区间聚合。缺失值保持为空，不用 0 或 50:50 代替。
    pub fn technical_stats(&self, window_days: i64) -> Result<TechnicalStats> {
        self.technical_stats_ending(window_days, Local::now().date_naive())
    }

    /// 按截至日统计配速分区步态动力学。供历史截面的能力画像复用，并过滤步行噪声与异常极值。
    pub(crate) fn technical_stats_ending(
        &self,
        window_days: i64,
        today: NaiveDate,
    ) -> Result<TechnicalStats> {
        let days = window_days.clamp(1, 3650);
        let start = today - Duration::days(days - 1);
        let zones = self.training_zones_ending(today)?;
        let mut accumulators: Vec<ZoneAccumulator> = zones
            .zones
            .iter()
            .map(|zone| ZoneAccumulator::new(zone.key))
            .collect();

        if !zones.zones.is_empty() {
            let (from, to) = (start.to_string(), today.to_string());
            let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
            let mut statement = self.conn.prepare(&format!(
                "SELECT workout_id, distance_meters,
                        COALESCE(NULLIF(moving_seconds, 0),
                            CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER)),
                        avg_cadence_spm, avg_stride_cm
                 FROM workouts_visible w
                 WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                   AND NOT EXISTS (
                       SELECT 1 FROM workout_local_state s
                       WHERE s.workout_id = w.workout_id
                         AND s.exclude_from_performance = 1)
                   AND start_time >= ?3 AND start_time < ?4
                   AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
                   AND (avg_cadence_spm IS NOT NULL OR avg_stride_cm IS NOT NULL OR sample_count > 0)"
            ))?;
            let rows = statement.query_map(params![from, to, lower, upper], |row| {
                Ok((
                    row.get::<_, String>(0)?,
                    row.get::<_, Option<f64>>(1)?,
                    row.get::<_, Option<i64>>(2)?,
                    row.get::<_, Option<f64>>(3)?,
                    row.get::<_, Option<f64>>(4)?,
                ))
            })?;
            for row in rows {
                let (workout_id, distance_m, seconds, cadence, stride) = row?;
                let Some(distance_m) = distance_m.filter(|value| *value > 0.0) else {
                    continue;
                };
                let Some(seconds) = seconds.filter(|value| *value > 0) else {
                    continue;
                };
                let mut sampled_cadence = false;
                let mut sampled_stride = false;
                let mut previous: Option<chrono::DateTime<chrono::Utc>> = None;
                let decoded = self.for_each_workout_sample(
                    &workout_id,
                    workout_codec::fields::SPEED
                        | workout_codec::fields::PACE
                        | workout_codec::fields::CADENCE
                        | workout_codec::fields::STRIDE
                        | workout_codec::fields::GROUND_CONTACT
                        | workout_codec::fields::VERTICAL_OSCILLATION
                        | workout_codec::fields::VERTICAL_RATIO,
                    |sample| {
                        let weight = previous
                            .map(|last| (sample.timestamp - last).num_seconds())
                            .filter(|gap| (1..=MAX_SAMPLE_GAP_SECONDS).contains(gap))
                            .unwrap_or(1) as f64;
                        previous = Some(sample.timestamp);
                        let sample_pace = sample
                            .speed
                            .filter(|value| value.is_finite() && *value > 0.0)
                            .map(|speed| 1000.0 / speed)
                            .or_else(|| {
                                sample
                                    .pace
                                    .filter(|value| value.is_finite() && *value > 0.0)
                                    .map(|pace_s_per_m| pace_s_per_m * 1000.0)
                            })
                            .filter(|pace| (120.0..=1_200.0).contains(pace));
                        let Some(sample_pace) = sample_pace else {
                            return Ok(());
                        };
                        let Some(index) = pace_zone_index(&zones.zones, sample_pace) else {
                            return Ok(());
                        };
                        let accumulator = &mut accumulators[index];
                        let cadence = positive_metric(sample.cadence).filter(|value| {
                            (FLIGHT_CADENCE_SPM.0..=FLIGHT_CADENCE_SPM.1).contains(value)
                        });
                        let stride = positive_metric(sample.stride_cm)
                            .filter(|value| (50.0..=250.0).contains(value));
                        let contact = positive_metric(sample.ground_contact_ms).filter(|value| {
                            (FLIGHT_GROUND_CONTACT_MS.0..=FLIGHT_GROUND_CONTACT_MS.1)
                                .contains(value)
                        });
                        let oscillation = positive_metric(sample.vertical_oscillation_mm)
                            .filter(|value| (20.0..=180.0).contains(value));
                        let ratio = oscillation
                            .zip(stride)
                            .map(|(mm, cm)| mm / (cm * 10.0) * 100.0)
                            .or_else(|| positive_metric(sample.vertical_ratio_pct))
                            .filter(|value| (2.0..=25.0).contains(value));
                        if [cadence, stride, contact, oscillation, ratio]
                            .iter()
                            .any(Option::is_some)
                        {
                            accumulator.workout_ids.insert(workout_id.clone());
                        }
                        if let Some(value) = cadence {
                            accumulator.cadence.add(value, weight);
                            // 单步时间 = 60000 / 步频（毫秒），和步频同权重累计。
                            accumulator.step_time.add(60_000.0 / value, weight);
                            sampled_cadence = true;
                        }
                        if let Some(value) = stride {
                            accumulator.stride.add(value, weight);
                            sampled_stride = true;
                        }
                        if let Some(value) = contact {
                            accumulator.ground_contact.add(value, weight);
                        }
                        if let Some(value) = oscillation {
                            accumulator.vertical_oscillation.add(value, weight);
                        }
                        if let Some(value) = ratio {
                            accumulator.vertical_ratio.add(value, weight);
                        }
                        Ok(())
                    },
                );
                if let Err(error) = decoded {
                    tracing::warn!("运动 {workout_id} 的技术序列无法解码，跳过逐点指标：{error}");
                }
                let pace = seconds as f64 * 1000.0 / distance_m;
                if let Some(index) = pace_zone_index(&zones.zones, pace) {
                    let accumulator = &mut accumulators[index];
                    if let Some(value) = positive_metric(cadence).filter(|value| {
                        !sampled_cadence
                            && (FLIGHT_CADENCE_SPM.0..=FLIGHT_CADENCE_SPM.1).contains(value)
                    }) {
                        accumulator.cadence.add(value, seconds as f64);
                        accumulator.workout_ids.insert(workout_id.clone());
                    }
                    if let Some(value) = positive_metric(stride)
                        .filter(|value| !sampled_stride && (50.0..=250.0).contains(value))
                    {
                        accumulator.stride.add(value, seconds as f64);
                        accumulator.workout_ids.insert(workout_id.clone());
                    }
                }
            }
        }

        Ok(TechnicalStats {
            window_days: days,
            power: zones.power,
            source: zones.source,
            zones: accumulators
                .into_iter()
                .map(ZoneAccumulator::into_stats)
                .collect(),
        })
    }

    /// 最近 `window_days` 天的夜间睡眠摘要。按本机时区计算入睡/起床时间，
    /// 跨午夜用圆形时间轴，避免把 23:50 和 00:10 当成 23 小时波动。
    pub fn sleep_summary(&self, window_days: i64) -> Result<SleepSummary> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        self.sleep_summary_between(start, today)
    }

    pub fn sleep_summary_between(&self, start: NaiveDate, end: NaiveDate) -> Result<SleepSummary> {
        let from = start.to_string();
        let to = end.to_string();
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
        let mut statement = self.conn.prepare(
            "SELECT date(end_time, 'localtime'), duration_minutes,
                    CAST(strftime('%H', start_time, 'localtime') AS INTEGER) * 60
                      + CAST(strftime('%M', start_time, 'localtime') AS INTEGER),
                    CAST(strftime('%H', end_time, 'localtime') AS INTEGER) * 60
                      + CAST(strftime('%M', end_time, 'localtime') AS INTEGER)
             FROM sleep_sessions_shown
             WHERE end_time >= ?3 AND end_time < ?4
               AND date(end_time, 'localtime') BETWEEN ?1 AND ?2
               AND duration_minutes >= 180
             ORDER BY date(end_time, 'localtime')",
        )?;
        let rows = statement.query_map(params![from, to, lower, upper], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, i64>(1)?,
                row.get::<_, i64>(2)?,
                row.get::<_, i64>(3)?,
            ))
        })?;
        let mut nights: BTreeMap<String, (i64, i64, i64)> = BTreeMap::new();
        for row in rows {
            let (date, duration, bedtime, wake) = row?;
            let keep = nights
                .get(&date)
                .is_none_or(|(current, _, _)| duration > *current);
            if keep {
                nights.insert(date, (duration, bedtime, wake));
            }
        }
        let days_vec: Vec<SleepSummaryDay> = nights
            .iter()
            .map(|(date, (duration, bedtime, wake))| SleepSummaryDay {
                date: date.clone(),
                duration_minutes: *duration,
                bedtime_minutes: *bedtime,
                wake_minutes: *wake,
            })
            .collect();
        let durations: Vec<f64> = days_vec
            .iter()
            .map(|day| day.duration_minutes as f64)
            .collect();
        let bedtimes: Vec<i64> = days_vec.iter().map(|day| day.bedtime_minutes).collect();
        let wakes: Vec<i64> = days_vec.iter().map(|day| day.wake_minutes).collect();
        let average_duration_minutes = (!durations.is_empty())
            .then(|| round1(durations.iter().sum::<f64>() / durations.len() as f64));
        let average_bedtime_minutes =
            circular_mean_minutes(&bedtimes, 18 * 60).map(|value| value.round());
        let average_wake_minutes =
            circular_mean_minutes(&wakes, 12 * 60).map(|value| value.round());
        let regularity_score = if bedtimes.len() >= 3 {
            let bedtime = circular_regularity(&bedtimes, 18 * 60);
            let wake = circular_regularity(&wakes, 12 * 60);
            match (bedtime, wake) {
                (Some(bedtime), Some(wake)) => Some(round1((bedtime + wake) / 2.0)),
                (Some(score), None) | (None, Some(score)) => Some(round1(score)),
                _ => None,
            }
        } else {
            None
        };
        Ok(SleepSummary {
            window_days: (end - start).num_days() + 1,
            nights: days_vec.len() as i64,
            average_duration_minutes,
            average_bedtime_minutes,
            average_wake_minutes,
            regularity_score,
            days: days_vec,
        })
    }

    /// 当前乳酸阈值心率与配速，取最近 365 天的最新读数。
    pub fn lactate_threshold(&self) -> Result<LactateThreshold> {
        self.lactate_threshold_ending(Local::now().date_naive())
    }

    /// 取截止日往前 365 天内的最新乳酸阈值读数（同日合并值优先）。
    pub(crate) fn lactate_threshold_ending(&self, end: NaiveDate) -> Result<LactateThreshold> {
        let start = (end - Duration::days(364)).to_string();
        let end_text = end.to_string();
        let reading = |metric: &str| -> Result<Option<ThresholdReading>> {
            let row: Option<(String, f64)> = self
                .conn
                .query_row(
                    "SELECT date, value FROM daily_metrics
                     WHERE metric = ?1 AND date BETWEEN ?2 AND ?3 AND value > 0
                     ORDER BY date DESC, (source_scope = 'user_fused') DESC, value DESC, id DESC
                     LIMIT 1",
                    params![metric, start, end_text],
                    |row| Ok((row.get(0)?, row.get(1)?)),
                )
                .optional()?;
            Ok(row
                .filter(|(_, value)| value.is_finite() && *value > 0.0)
                .map(|(date, value)| ThresholdReading { date, value }))
        };
        Ok(LactateThreshold {
            hr: reading("lactate_threshold_hr")?,
            pace: reading("lactate_threshold_pace")?,
        })
    }

    fn analytics_thresholds(&self) -> Result<Option<AthleteThresholds>> {
        let profile = self.athlete_profile()?;
        let max_hr = profile
            .observed_max_hr
            .map(f64::from)
            .or_else(|| profile.device_max_hr.as_ref().map(|value| value.value));
        let resting_hr = profile
            .resting_hr_30d_average
            .or_else(|| profile.resting_hr.as_ref().map(|value| value.value));
        Ok(match (max_hr, resting_hr) {
            (Some(max_hr), Some(resting_hr)) if max_hr > resting_hr => {
                Some(AthleteThresholds { max_hr, resting_hr })
            }
            _ => None,
        })
    }

    fn analytics_workouts(
        &self,
        start: NaiveDate,
        end: NaiveDate,
    ) -> Result<Vec<AnalyticalWorkout>> {
        let mut statement = self.conn.prepare(
            "SELECT workout_id, date(start_time, 'localtime'),
                    COALESCE(workout_type_override, workout_type),
                    start_time,
                    COALESCE(NULLIF(moving_seconds, 0),
                        CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER)),
                    distance_meters,
                    avg_hr
             FROM workouts_visible
             WHERE date(start_time, 'localtime') BETWEEN ?1 AND ?2
             ORDER BY start_time",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            Ok(AnalyticalWorkout {
                workout_id: row.get(0)?,
                day: row.get(1)?,
                kind: row.get(2)?,
                start_time: row.get(3)?,
                duration_seconds: row.get(4)?,
                distance_m: row.get(5)?,
                avg_hr: row.get(6)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    fn analytics_samples(&self, workout_id: &str, start_time: &str) -> Result<Vec<TrainingSample>> {
        let start = parse_datetime(start_time, "workouts.start_time")?.timestamp();
        let mut samples = Vec::new();
        let decoded = self.for_each_workout_sample(
            workout_id,
            workout_codec::fields::SPEED
                | workout_codec::fields::PACE
                | workout_codec::fields::HEART_RATE
                | workout_codec::fields::ALTITUDE
                | workout_codec::fields::CADENCE
                | workout_codec::fields::GROUND_CONTACT
                | workout_codec::fields::VERTICAL_OSCILLATION,
            |sample| {
                let speed = sample.speed.or_else(|| {
                    sample
                        .pace
                        .filter(|pace| *pace > 0.0)
                        .map(|pace| 1.0 / pace)
                });
                samples.push(TrainingSample {
                    offset_seconds: sample.timestamp.timestamp() - start,
                    speed_mps: speed.filter(|value| value.is_finite() && *value > 0.0),
                    heart_rate: sample
                        .heart_rate
                        .map(f64::from)
                        .filter(|value| value.is_finite() && *value > 0.0),
                    altitude_m: sample.altitude_m.filter(|value| value.is_finite()),
                    cadence_spm: sample
                        .cadence
                        .filter(|value| value.is_finite() && *value > 0.0),
                    ground_contact_ms: sample
                        .ground_contact_ms
                        .filter(|value| value.is_finite() && *value > 0.0),
                    vertical_oscillation_mm: sample
                        .vertical_oscillation_mm
                        .filter(|value| value.is_finite() && *value > 0.0),
                });
                Ok(())
            },
        );
        if let Err(error) = decoded {
            // 一条运动的 blob 坏了只影响它自己的强度估算，不能把整轮回填打断。
            tracing::warn!("运动 {workout_id} 的序列无法解码，跳过：{error}");
            return Ok(Vec::new());
        }
        Ok(samples
            .into_iter()
            .filter(|sample| sample.offset_seconds >= 0)
            .collect())
    }

    fn recompute_daily_performance(
        &self,
        start: NaiveDate,
        end: NaiveDate,
        trimp_by_day: &BTreeMap<String, Vec<Option<f64>>>,
    ) -> Result<()> {
        let metrics =
            self.daily_metrics_map(start - Duration::days(RECOVERY_BASELINE_DAYS), end)?;
        // 基线窗口要看到 start 之前，睡眠时长也得往前多取一段。
        let sleeps = self.sleep_minutes_map(start - Duration::days(RECOVERY_BASELINE_DAYS), end)?;
        let power_history =
            self.instant_power_history(start - Duration::days(analytics_power_window()), end)?;
        let PriorPerformance {
            mut state,
            trimp: mut daily_trimp,
        } = self.prior_daily_performance(start)?;

        self.conn.execute(
            "DELETE FROM daily_performance WHERE date >= ?1",
            [start.to_string()],
        )?;

        let mut day = start;
        while day <= end {
            let key = day.to_string();
            let observations = metrics.get(&key);
            let resting_hr = observations.and_then(|row| row.get("resting_hr")).copied();
            let sleep_hrv = observations.and_then(|row| row.get("sleep_hrv")).copied();
            let sleep_minutes = sleeps.get(&key).copied();
            let has_daily_signal = resting_hr.is_some_and(|value| value > 0.0)
                || sleep_hrv.is_some_and(|value| value > 0.0)
                || sleep_minutes.is_some_and(|value| value > 0);
            let trimp_total = match trimp_by_day.get(&key) {
                Some(values) => values.iter().copied().sum::<Option<f64>>(),
                None if day < end && has_daily_signal => Some(0.0),
                None => None,
            };
            if let Some(load) = trimp_total {
                state = state.advance(load);
            } else if !trimp_by_day.contains_key(&key) && !has_daily_signal && day < end {
                // 完全没有佩戴和训练记录的历史间隙日仍需按 0 负荷自然衰减 CTL/ATL，
                // 但当日 `trimp_total` 和 `form` 维持为空，不把部分缺测心率日误作休息日。
                state = state.advance(0.0);
            }
            daily_trimp.insert(key.clone(), trimp_total);
            let form = trimp_total
                .filter(|_| enough_training_state_history(&daily_trimp, day))
                .map(|_| state.form());
            let recovery_score = recovery(RecoveryInput {
                sleep_minutes: sleep_minutes.map(|minutes| minutes as f64),
                sleep_baseline: personal_baseline(
                    &baseline_sleep_values(&sleeps, day),
                    RECOVERY_SIGMA_FLOOR_SLEEP_MINUTES,
                ),
                sleep_hrv,
                hrv_baseline: personal_baseline(
                    &baseline_metric_values(&metrics, day, "sleep_hrv"),
                    RECOVERY_SIGMA_FLOOR_HRV_MS,
                ),
                resting_hr,
                rhr_baseline: personal_baseline(
                    &baseline_metric_values(&metrics, day, "resting_hr"),
                    RECOVERY_SIGMA_FLOOR_RHR_BPM,
                ),
            });
            let current = current_power_for_day(&power_history, day);
            self.conn.execute(
                "INSERT OR REPLACE INTO daily_performance
                    (date, current_power, trimp_total, fitness, fatigue, form, recovery_score,
                     fully_recovered, analysis_rev, computed_at)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)",
                params![
                    key,
                    current,
                    trimp_total,
                    state.fitness,
                    state.fatigue,
                    form,
                    recovery_score.score.map(i64::from),
                    recovery_score
                        .fully_recovered
                        .map(|value| if value { 1i64 } else { 0i64 }),
                    ANALYTICS_REVISION,
                    Utc::now().to_rfc3339(),
                ],
            )?;
            day += Duration::days(1);
        }
        Ok(())
    }

    fn daily_metrics_map(
        &self,
        start: NaiveDate,
        end: NaiveDate,
    ) -> Result<HashMap<String, HashMap<String, f64>>> {
        let days = (end - start).num_days() + 1;
        let names = vec!["sleep_hrv".to_string(), "resting_hr".to_string()];
        let mut map: HashMap<String, HashMap<String, f64>> = HashMap::new();
        for series in self.metric_series(&names, days)? {
            for point in series.points {
                map.entry(point.date)
                    .or_default()
                    .insert(series.metric.clone(), point.value);
            }
        }
        Ok(map)
    }

    fn sleep_minutes_map(&self, start: NaiveDate, end: NaiveDate) -> Result<HashMap<String, i64>> {
        let mut statement = self.conn.prepare(
            "SELECT date(end_time, 'localtime') AS day, duration_minutes
             FROM sleep_sessions_shown
             WHERE date(end_time, 'localtime') BETWEEN ?1 AND ?2
             ORDER BY day, duration_minutes DESC",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            Ok((row.get::<_, String>(0)?, row.get::<_, i64>(1)?))
        })?;
        let mut map = HashMap::new();
        for row in rows {
            let (day, minutes) = row?;
            map.entry(day).or_insert(minutes);
        }
        Ok(map)
    }

    fn instant_power_history(
        &self,
        start: NaiveDate,
        end: NaiveDate,
    ) -> Result<Vec<PowerHistoryPoint>> {
        let mut statement = self.conn.prepare(
            "SELECT date(w.start_time, 'localtime'), a.instant_power,
                    a.stable_seconds, a.confidence
             FROM workout_analytics a
             JOIN workouts w ON w.workout_id = a.workout_id
             WHERE a.instant_power IS NOT NULL
               AND date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
             ORDER BY w.start_time",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, f64>(1)?,
                row.get::<_, i64>(2)?,
                row.get::<_, String>(3)?,
            ))
        })?;
        let mut history = Vec::new();
        for row in rows {
            let (day, power, stable_seconds, confidence) = row?;
            if let Ok(date) = NaiveDate::parse_from_str(&day, "%Y-%m-%d") {
                history.push(PowerHistoryPoint {
                    day: date,
                    power,
                    stable_seconds,
                    confidence,
                });
            }
        }
        Ok(history)
    }

    fn prior_daily_performance(&self, start: NaiveDate) -> Result<PriorPerformance> {
        let mut prior = PriorPerformance::default();
        {
            let mut statement = self.conn.prepare(
                "SELECT fitness, fatigue FROM daily_performance
                 WHERE date < ?1 AND analysis_rev=?2 ORDER BY date DESC LIMIT 1",
            )?;
            let row = statement
                .query_row(params![start.to_string(), ANALYTICS_REVISION], |row| {
                    Ok((row.get::<_, Option<f64>>(0)?, row.get::<_, Option<f64>>(1)?))
                })
                .optional()?;
            if let Some((fitness, fatigue)) = row {
                prior.state = crate::analytics::BanisterState {
                    fitness: fitness.unwrap_or(0.0),
                    fatigue: fatigue.unwrap_or(0.0),
                };
            }
        }
        {
            let mut statement = self.conn.prepare(
                "SELECT date, trimp_total FROM daily_performance
                 WHERE date < ?1 AND date >= ?2 AND analysis_rev=?3 AND trimp_total IS NOT NULL",
            )?;
            let rows = statement.query_map(
                params![
                    start.to_string(),
                    (start - Duration::days(RECOVERY_BASELINE_DAYS)).to_string(),
                    ANALYTICS_REVISION
                ],
                |row| Ok((row.get::<_, String>(0)?, row.get::<_, f64>(1)?)),
            )?;
            for row in rows {
                let (date, trimp) = row?;
                prior.trimp.insert(date, Some(trimp));
            }
        }
        Ok(prior)
    }

    fn running_trimp_between(&self, start: &str, end: &str) -> Result<Option<f64>> {
        let (lower, upper) = super::utc_bounds_or_unbounded(start, end);
        Ok(self.conn.query_row(
            &format!(
                "SELECT SUM(a.trimp)
                 FROM workouts_visible w
                 JOIN workout_analytics a ON a.workout_id = w.workout_id
                 WHERE w.start_time >= ?3 AND w.start_time < ?4
                   AND date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
                   AND COALESCE(w.workout_type_override, w.workout_type) IN ({RUN_TYPES_SQL})"
            ),
            params![start, end, lower, upper],
            |row| row.get(0),
        )?)
    }

    fn window_stats(
        &self,
        start: NaiveDate,
        end: NaiveDate,
        running_load_only: bool,
    ) -> Result<WindowStats> {
        let start_text = start.to_string();
        let end_text = end.to_string();
        let (lower, upper) = super::utc_bounds_or_unbounded(&start_text, &end_text);
        let (workouts, distance, seconds) = self.conn.query_row(
            &format!(
                "SELECT COUNT(*), COALESCE(SUM(distance_meters), 0),
                        COALESCE(SUM(COALESCE(NULLIF(moving_seconds, 0),
                            CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER))), 0)
                 FROM workouts_visible
                 WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                   AND start_time >= ?3 AND start_time < ?4
                   AND date(start_time, 'localtime') BETWEEN ?1 AND ?2"
            ),
            params![start_text, end_text, lower, upper],
            |row| Ok((row.get(0)?, row.get(1)?, row.get(2)?)),
        )?;

        let current_power = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                params![start_text, end_text],
                |row| row.get(0),
            )
            .optional()?;

        let trimp_total: Option<f64> = if running_load_only {
            self.running_trimp_between(&start_text, &end_text)?
        } else {
            self.conn.query_row(
                "SELECT SUM(trimp_total) FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND trimp_total IS NOT NULL",
                params![start_text, end_text],
                |row| row.get(0),
            )?
        };

        let (recovered, days_with_data): (i64, i64) = self.conn.query_row(
            "SELECT COALESCE(SUM(CASE WHEN fully_recovered = 1 THEN 1 ELSE 0 END), 0), COUNT(*)
             FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND fully_recovered IS NOT NULL",
            params![start_text, end_text],
            |row| Ok((row.get(0)?, row.get(1)?)),
        )?;

        Ok(WindowStats {
            workouts,
            distance_m: distance,
            moving_seconds: seconds,
            current_power,
            trimp_total,
            recovery_ratio: (days_with_data > 0)
                .then(|| round1(recovered as f64 / days_with_data as f64 * 100.0)),
        })
    }
}

#[derive(Debug, Default)]
struct WeightedMean {
    sum: f64,
    weight: f64,
}

impl WeightedMean {
    fn add(&mut self, value: f64, weight: f64) {
        if value.is_finite() && weight.is_finite() && weight > 0.0 {
            self.sum += value * weight;
            self.weight += weight;
        }
    }

    fn value(self) -> Option<f64> {
        (self.weight > 0.0).then(|| round1(self.sum / self.weight))
    }
}

#[derive(Debug)]
struct ZoneAccumulator {
    key: String,
    workout_ids: HashSet<String>,
    cadence: WeightedMean,
    /// 平均单步时间（毫秒，60000/步频），供推腾空时间。
    step_time: WeightedMean,
    stride: WeightedMean,
    ground_contact: WeightedMean,
    vertical_oscillation: WeightedMean,
    vertical_ratio: WeightedMean,
}

impl ZoneAccumulator {
    fn new(key: &str) -> Self {
        Self {
            key: key.to_string(),
            workout_ids: HashSet::new(),
            cadence: WeightedMean::default(),
            step_time: WeightedMean::default(),
            stride: WeightedMean::default(),
            ground_contact: WeightedMean::default(),
            vertical_oscillation: WeightedMean::default(),
            vertical_ratio: WeightedMean::default(),
        }
    }

    fn into_stats(self) -> TechnicalZoneStats {
        let cadence_spm = self.cadence.value();
        let ground_contact_ms = self.ground_contact.value();
        let (flight_time_ms, contact_flight_ratio) =
            flight_metrics(cadence_spm, self.step_time.value(), ground_contact_ms);
        TechnicalZoneStats {
            key: self.key,
            workouts: self.workout_ids.len() as i64,
            cadence_spm,
            stride_cm: self.stride.value(),
            ground_contact_ms,
            vertical_oscillation_mm: self.vertical_oscillation.value(),
            vertical_ratio_pct: self.vertical_ratio.value(),
            flight_time_ms,
            contact_flight_ratio,
            ground_contact_balance_left_pct: None,
            ground_contact_balance_right_pct: None,
        }
    }
}

fn thresholds_for_day(
    base: AthleteThresholds,
    day: NaiveDate,
    metrics: &HashMap<String, HashMap<String, f64>>,
) -> AthleteThresholds {
    let mut sum = 0.0;
    let mut count = 0usize;
    for offset in 0..30 {
        let key = (day - Duration::days(offset)).to_string();
        if let Some(value) = metrics
            .get(&key)
            .and_then(|row| row.get("resting_hr"))
            .copied()
            .filter(|value| value.is_finite() && (25.0..=120.0).contains(value))
        {
            sum += value;
            count += 1;
        }
    }
    if count >= 3 {
        let mean = sum / count as f64;
        if mean < base.max_hr - 20.0 {
            return AthleteThresholds {
                max_hr: base.max_hr,
                resting_hr: mean,
            };
        }
    }
    base
}

fn positive_metric(value: Option<f64>) -> Option<f64> {
    value.filter(|value| value.is_finite() && *value > 0.0)
}

/// 推腾空时间的可信范围：步频 spm、触地时间毫秒。
const FLIGHT_CADENCE_SPM: (f64, f64) = (120.0, 230.0);
const FLIGHT_GROUND_CONTACT_MS: (f64, f64) = (100.0, 450.0);
/// 腾空时间低于这个值不可信，宁缺毋滥。
const FLIGHT_TIME_MIN_MS: f64 = 20.0;

/// 由平均单步时间减平均触地时间推腾空时间，并给出触地-腾空比。
///
/// 步频、触地任一缺测或超出可信范围时不估；左右平衡数据源没有，永远为空。
fn flight_metrics(
    cadence_spm: Option<f64>,
    step_time_ms: Option<f64>,
    ground_contact_ms: Option<f64>,
) -> (Option<f64>, Option<f64>) {
    let (Some(cadence), Some(step_time), Some(contact)) =
        (cadence_spm, step_time_ms, ground_contact_ms)
    else {
        return (None, None);
    };
    let cadence_range = FLIGHT_CADENCE_SPM.0..=FLIGHT_CADENCE_SPM.1;
    let contact_range = FLIGHT_GROUND_CONTACT_MS.0..=FLIGHT_GROUND_CONTACT_MS.1;
    if !cadence_range.contains(&cadence) || !contact_range.contains(&contact) {
        return (None, None);
    }
    let flight = step_time - contact;
    if !flight.is_finite() || flight <= FLIGHT_TIME_MIN_MS {
        return (None, None);
    }
    (
        Some(round1(flight)),
        Some((flight / contact * 100.0).round() / 100.0),
    )
}

#[derive(Debug, Default)]
struct PriorPerformance {
    state: crate::analytics::BanisterState,
    trimp: BTreeMap<String, Option<f64>>,
}

/// 当前跑力历史里的一条：锚定后的即时跑力加上算质量乘子要用的元数据。
#[derive(Debug, Clone)]
struct PowerHistoryPoint {
    day: NaiveDate,
    power: f64,
    stable_seconds: i64,
    confidence: String,
}

fn analytics_power_window() -> i64 {
    crate::analytics::CURRENT_POWER_WINDOW_DAYS as i64
}

fn current_power_for_day(history: &[PowerHistoryPoint], day: NaiveDate) -> Option<f64> {
    let points: Vec<DatedPower> = history
        .iter()
        .filter(|point| point.day <= day)
        .map(|point| DatedPower {
            days_ago: (day - point.day).num_days() as f64,
            power: point.power,
            quality: power_quality_factor(
                Confidence::from_stored(&point.confidence),
                point.stable_seconds,
            ),
        })
        .collect();
    current_power(&points)
}

/// 锚定中心：窗口内同面训练的加权中位即时跑力。样本不足时 `None`。
///
/// 两类地面分开传；合并中心把两个切片串起来一起算。
fn anchor_center(
    first: &[(NaiveDate, f64)],
    second: &[(NaiveDate, f64)],
    day: NaiveDate,
) -> Option<f64> {
    let window_start = day - Duration::days(POWER_ANCHOR_CENTER_WINDOW_DAYS);
    let mut weighted: Vec<(f64, f64)> = first
        .iter()
        .chain(second.iter())
        .filter(|(date, _)| *date > window_start && *date <= day)
        .map(|(date, power)| {
            let age = (day - *date).num_days() as f64;
            (*power, (-age / POWER_ANCHOR_CENTER_HALF_LIFE_DAYS).exp2())
        })
        .collect();
    if weighted.len() < POWER_ANCHOR_MIN_RUNS {
        return None;
    }
    weighted_median(&mut weighted)
}

/// 当天的成绩锚点：截至当天（含）往前 180 天内的近期加权综合跑力。
fn anchor_power(efforts: &[(NaiveDate, &PerformanceEffort)], day: NaiveDate) -> Option<f64> {
    let window_start = day - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
    let window: Vec<PerformanceEffort> = efforts
        .iter()
        .filter(|(date, _)| *date >= window_start && *date <= day)
        .map(|(_, effort)| (*effort).clone())
        .collect();
    if window.is_empty() {
        return None;
    }
    composite_power(&select_best_efforts(window), day)
}

/// 锚定缩放 = 成绩锚点 ÷ 中心，夹到上下限；缺锚点或缺中心时保持原值。
fn anchor_scale(anchor: Option<f64>, center: Option<f64>, center_fallback: Option<f64>) -> f64 {
    let Some(anchor) = anchor else {
        return 1.0;
    };
    let Some(center) = center.or(center_fallback) else {
        return 1.0;
    };
    if !center.is_finite() || center <= 0.0 {
        return 1.0;
    }
    (anchor / center).clamp(POWER_ANCHOR_SCALE_MIN, POWER_ANCHOR_SCALE_MAX)
}

/// 按权重取中位数：累计权重过半的那一个值。
fn weighted_median(values: &mut [(f64, f64)]) -> Option<f64> {
    if values.is_empty() {
        return None;
    }
    values.sort_by(|left, right| {
        left.0
            .partial_cmp(&right.0)
            .unwrap_or(std::cmp::Ordering::Equal)
    });
    let total: f64 = values.iter().map(|(_, weight)| *weight).sum();
    let mut accumulated = 0.0;
    for (value, weight) in values.iter() {
        accumulated += weight;
        if accumulated >= total / 2.0 {
            return Some(*value);
        }
    }
    values.last().map(|(value, _)| *value)
}

fn enough_training_state_history(daily: &BTreeMap<String, Option<f64>>, day: NaiveDate) -> bool {
    let known_days = (0..TRAINING_STATE_WINDOW_DAYS)
        .filter(|offset| {
            daily
                .get(&(day - Duration::days(*offset)).to_string())
                .is_some_and(Option::is_some)
        })
        .count();
    known_days >= TRAINING_STATE_MIN_OBSERVED_DAYS
        && (0..RECOVERY_BASELINE_DAYS).any(|offset| {
            daily
                .get(&(day - Duration::days(offset)).to_string())
                .is_some_and(|load| load.is_some_and(|value| value > 0.0))
        })
}

/// 基线窗口内某指标的历史读数，只留正的有限值。
fn baseline_metric_values(
    metrics: &HashMap<String, HashMap<String, f64>>,
    day: NaiveDate,
    metric: &str,
) -> Vec<f64> {
    (1..=RECOVERY_BASELINE_DAYS)
        .filter_map(|offset| {
            metrics
                .get(&(day - Duration::days(offset)).to_string())?
                .get(metric)
                .copied()
        })
        .filter(|value| value.is_finite() && *value > 0.0)
        .collect()
}

/// 基线窗口内的主睡时长，只留正的有限值。
fn baseline_sleep_values(sleeps: &HashMap<String, i64>, day: NaiveDate) -> Vec<f64> {
    (1..=RECOVERY_BASELINE_DAYS)
        .filter_map(|offset| {
            sleeps
                .get(&(day - Duration::days(offset)).to_string())
                .copied()
        })
        .map(|minutes| minutes as f64)
        .filter(|value| value.is_finite() && *value > 0.0)
        .collect()
}

fn pace(moving_seconds: f64, distance_m: f64) -> Option<f64> {
    (distance_m > 0.0).then(|| round1(moving_seconds * 1000.0 / distance_m))
}

/// 窗口内周均训练负荷：原始 Banister TRIMP 换算的周均值，不封顶。
///
/// 曾经有 ×4 再封顶 1000 的「展示分」，和单次设备负荷、周期 TRIMP 汇总
/// 三种口径并存；现在所有出口共用原始 TRIMP 这一个尺度。
fn weekly_score(trimp_total: f64, window_days: i64) -> u32 {
    let weeks = (window_days as f64 / 7.0).max(1.0);
    (trimp_total.max(0.0) / weeks).round() as u32
}

fn circular_mean_minutes(values: &[i64], origin_minutes: i64) -> Option<f64> {
    if values.is_empty() {
        return None;
    }
    let tau = std::f64::consts::TAU;
    let origin = origin_minutes as f64;
    let sin = values
        .iter()
        .map(|value| (*value as f64 - origin) * tau / 1440.0)
        .map(f64::sin)
        .sum::<f64>();
    let cos = values
        .iter()
        .map(|value| (*value as f64 - origin) * tau / 1440.0)
        .map(f64::cos)
        .sum::<f64>();
    if sin.abs() < f64::EPSILON && cos.abs() < f64::EPSILON {
        return None;
    }
    Some((origin + sin.atan2(cos) * 1440.0 / tau).rem_euclid(1440.0))
}

fn circular_regularity(values: &[i64], origin_minutes: i64) -> Option<f64> {
    if values.len() < 3 {
        return None;
    }
    let mean = circular_mean_minutes(values, origin_minutes)?;
    let variance = values
        .iter()
        .map(|value| {
            let difference = (*value as f64 - mean + 720.0).rem_euclid(1440.0) - 720.0;
            difference * difference
        })
        .sum::<f64>()
        / values.len() as f64;
    Some((100.0 - variance.sqrt() / 120.0 * 100.0).clamp(0.0, 100.0))
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

#[cfg(test)]
mod anchor_tests {
    use super::*;

    fn assert_close(actual: f64, expected: f64, tolerance: f64) {
        assert!(
            (actual - expected).abs() <= tolerance,
            "expected {expected} ± {tolerance}, got {actual}"
        );
    }

    #[test]
    fn anchor_center_needs_five_recent_runs() {
        let day = NaiveDate::from_ymd_opt(2026, 6, 30).expect("valid date");
        let runs: Vec<(NaiveDate, f64)> = (1..=5)
            .map(|age| (day - Duration::days(age), 50.0))
            .collect();
        assert_close(
            anchor_center(&runs, &[], day).expect("five runs"),
            50.0,
            1e-9,
        );
        assert!(anchor_center(&runs[..4], &[], day).is_none());
        // 一类不足时退回合并中心：4 次户外 + 1 次跑台。
        let treadmill = vec![(day - Duration::days(2), 45.0)];
        assert_close(
            anchor_center(&runs[..4], &treadmill, day).expect("five combined"),
            50.0,
            1e-9,
        );
    }

    #[test]
    fn anchor_center_weights_recent_runs_more() {
        let day = NaiveDate::from_ymd_opt(2026, 6, 30).expect("valid date");
        let runs: Vec<(NaiveDate, f64)> = [(1, 60.0), (2, 60.0), (3, 60.0), (4, 60.0), (50, 40.0)]
            .into_iter()
            .map(|(age, power)| (day - Duration::days(age), power))
            .collect();
        // 60 分位上下各两次，50 天前的一次压不动中位数。
        assert_close(
            anchor_center(&runs, &[], day).expect("five runs"),
            60.0,
            1e-9,
        );
    }

    #[test]
    fn anchor_scale_clamps_and_falls_back_to_one() {
        assert_close(
            anchor_scale(Some(50.0), Some(45.0), None),
            50.0 / 45.0,
            1e-9,
        );
        assert_close(
            anchor_scale(Some(120.0), Some(50.0), None),
            POWER_ANCHOR_SCALE_MAX,
            1e-9,
        );
        assert_close(
            anchor_scale(Some(20.0), Some(50.0), None),
            POWER_ANCHOR_SCALE_MIN,
            1e-9,
        );
        // 缺锚点或缺中心：保持原值。
        assert_close(anchor_scale(None, Some(50.0), None), 1.0, 1e-9);
        assert_close(anchor_scale(Some(50.0), None, None), 1.0, 1e-9);
        // 类型中心缺失时退回合并中心。
        assert_close(
            anchor_scale(Some(50.0), None, Some(45.0)),
            50.0 / 45.0,
            1e-9,
        );
    }

    #[test]
    fn flight_time_follows_step_time_minus_ground_contact() {
        // 步频 180 → 单步 333.3 ms，触地 250 ms → 腾空 83.3 ms。
        let (flight, ratio) = flight_metrics(Some(180.0), Some(60000.0 / 180.0), Some(250.0));
        assert_eq!(flight, Some(83.3));
        assert_eq!(ratio, Some(0.33));
        // 缺任一输入、范围不可信、腾空太小都不给。
        assert_eq!(flight_metrics(Some(180.0), None, Some(250.0)), (None, None));
        assert_eq!(
            flight_metrics(Some(100.0), Some(600.0), Some(250.0)),
            (None, None)
        );
        assert_eq!(
            flight_metrics(Some(180.0), Some(260.0), Some(250.0)),
            (None, None)
        );
    }
}
