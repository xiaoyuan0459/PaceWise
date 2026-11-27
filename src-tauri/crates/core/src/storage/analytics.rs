//! 训练分析的落库与查询。
//!
//! 纯算法在 `crate::analytics`；这里负责取数、物化、回放和给 App 的查询门面。
//! 页面只读 `daily_performance` / `workout_analytics`，不扫描逐秒采样。

use super::*;

use crate::analytics::{
    current_power, display_load, instant_power, pace_zone_index, recovery, stats_buckets,
    stats_has_next, stats_has_previous, stats_range, trimp, AthleteThresholds, DatedPower,
    RecoveryInput, StatsPeriod, TrainingSample,
};

use chrono::{Duration, Local, NaiveDate};

use serde::Serialize;

use std::collections::{BTreeMap, HashMap};

/// 分析结果的结构版本。算法或参数变化时往前走一格，触发一次全量回放。
pub const ANALYTICS_REVISION: &str = "pacebridge-analytics-2026-11-v1";

const ANALYTICS_META_KEY: &str = "analytics_revision";

/// 日常增量重算的窗口。
pub const DEFAULT_ANALYTICS_DAYS: i64 = 180;

/// 第一次生成分析时回填多久。当前跑力需要 42 天历史，恢复需要 28 天；
/// 两年足够，且不会让老库第一次打开等太久。
const BACKFILL_ANALYTICS_DAYS: i64 = 730;

const RUN_TYPES: [&str; 3] = ["run", "trail_running", "treadmill"];

const RUN_TYPES_SQL: &str = "'run', 'trail_running', 'treadmill'";

/// 一次窗口查询的五个核心指标 + 上一周期同长度窗口的对照。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MetricSummary {
    pub window_days: i64,
    /// 心率跑力（即时跑力的 42 天滚动值）。
    pub current_power: Option<f64>,
    pub previous_power: Option<f64>,
    pub distance_meters: f64,
    pub previous_distance_meters: f64,
    pub avg_pace_sec_per_km: Option<f64>,
    pub previous_avg_pace_sec_per_km: Option<f64>,
    pub training_load: Option<f64>,
    pub previous_training_load: Option<f64>,
    /// 周均负荷映射到 0–1000。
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

/// 一个配速区间里的步频 / 步幅均值。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TechnicalZoneStats {
    /// 与训练配速区间同一套键：`easy` … `repetition`。
    pub key: String,
    pub workouts: i64,
    pub cadence_spm: Option<f64>,
    pub stride_cm: Option<f64>,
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
        let workouts = self.analytics_workouts(start, today)?;
        let mut trimp_by_day: BTreeMap<String, Vec<Option<f64>>> = BTreeMap::new();

        for workout in &workouts {
            let samples = self.analytics_samples(&workout.workout_id, &workout.start_time)?;
            let power = if RUN_TYPES.contains(&workout.kind.as_str()) {
                thresholds.map(|thresholds| instant_power(&samples, thresholds))
            } else {
                None
            };
            let trimp_value = thresholds.and_then(|thresholds| {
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

            let (instant, gap_pace, efficiency, stable_seconds, confidence) = match power {
                Some(power) => (
                    power.power,
                    power.gap_pace_sec_km,
                    power.aerobic_efficiency,
                    power.stable_seconds,
                    power.confidence.as_str(),
                ),
                None => (None, None, None, 0, "low"),
            };
            self.conn.execute(
                "INSERT INTO workout_analytics
                    (workout_id, instant_power, gap_pace_sec_km, aerobic_efficiency, trimp,
                     stable_seconds, confidence, analysis_rev, computed_at)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)
                 ON CONFLICT(workout_id) DO UPDATE SET
                    instant_power = excluded.instant_power,
                    gap_pace_sec_km = excluded.gap_pace_sec_km,
                    aerobic_efficiency = excluded.aerobic_efficiency,
                    trimp = excluded.trimp,
                    stable_seconds = excluded.stable_seconds,
                    confidence = excluded.confidence,
                    analysis_rev = excluded.analysis_rev,
                    computed_at = excluded.computed_at",
                params![
                    workout.workout_id,
                    instant,
                    gap_pace,
                    efficiency,
                    trimp_value,
                    stable_seconds,
                    confidence,
                    ANALYTICS_REVISION,
                    Utc::now().to_rfc3339(),
                ],
            )?;
        }

        self.recompute_daily_performance(start, today, &trimp_by_day)?;
        self.set_app_meta(ANALYTICS_META_KEY, ANALYTICS_REVISION)?;
        Ok(workouts.len())
    }

    /// 最近一个窗口的五个指标。
    pub fn metric_summary(&self, window_days: i64) -> Result<MetricSummary> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let previous_start = start - Duration::days(days);
        let previous_end = start - Duration::days(1);

        let current = self.window_stats(start, today)?;
        let previous = self.window_stats(previous_start, previous_end)?;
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
        let mut statement = self.conn.prepare(
            "SELECT date, recovery_score, fully_recovered FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 ORDER BY date",
        )?;
        let rows = statement.query_map(params![start.to_string(), today.to_string()], |row| {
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
            "SELECT date, fitness, fatigue, form FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 ORDER BY date",
        )?;
        let rows = statement.query_map(params![start.to_string(), today.to_string()], |row| {
            Ok(LoadStatePoint {
                date: row.get(0)?,
                fitness: row.get(1)?,
                fatigue: row.get(2)?,
                form: row.get(3)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<Vec<_>, _>>()?)
    }

    /// 自然周 / 月 / 年 / 全部的跑步汇总。
    ///
    /// `offset` 以所选周期为单位前后移动；`all` 忽略它，从库里最早一条跑步
    /// 开始算到本机今天。
    pub fn period_stats(&self, period: &str, offset: i64) -> Result<PeriodStats> {
        let period = StatsPeriod::parse(period)
            .ok_or_else(|| ZeppBridgeError::ConfigError(format!("未知的统计周期: {period}")))?;
        let today = Local::now().date_naive();
        let earliest = self.earliest_run_date()?;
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

        let mut statement = self.conn.prepare(&format!(
            "SELECT date(start_time, 'localtime'), distance_meters,
                    COALESCE(NULLIF(moving_seconds, 0),
                        CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER)),
                    avg_hr
             FROM workouts_visible
             WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
               AND date(start_time, 'localtime') BETWEEN ?1 AND ?2"
        ))?;
        let rows = statement.query_map(
            params![range.start.to_string(), range.end.to_string()],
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
        let training_load: Option<f64> = self.conn.query_row(
            &format!(
                "SELECT SUM(a.trimp)
                 FROM workout_analytics a
                 JOIN workouts_visible w ON w.workout_id = a.workout_id
                 WHERE COALESCE(w.workout_type_override, w.workout_type) IN ({RUN_TYPES_SQL})
                   AND date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
                   AND a.trimp IS NOT NULL"
            ),
            params![range.start.to_string(), range.end.to_string()],
            |row| row.get(0),
        )?;
        let current_power: Option<f64> = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                params![range.start.to_string(), range.end.to_string()],
                |row| row.get(0),
            )
            .optional()?;
        let avg_hr = if hr_seconds > 0 {
            Some(round1(hr_weighted / hr_seconds as f64))
        } else if hr_count > 0 {
            Some(round1(hr_sum / hr_count as f64))
        } else {
            None
        };

        Ok(PeriodStats {
            period: period.as_str().to_string(),
            start: range.start.to_string(),
            end: range.end.to_string(),
            granularity: range.bucket.as_str().to_string(),
            has_previous: stats_has_previous(period, offset, today, earliest),
            has_next: stats_has_next(period, offset, today, earliest),
            workouts,
            distance_meters: round1(distance),
            moving_seconds: moving,
            avg_pace_sec_per_km: pace(moving as f64, distance),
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

    /// 最近 `window_days` 天按配速区间汇总的步频 / 步幅。
    ///
    /// 只统计带步频或步幅数据的跑步；区间由当前跑力换算，和配速区间卡片同源。
    pub fn technical_stats(&self, window_days: i64) -> Result<TechnicalStats> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let zones = self.training_zones()?;
        let mut accumulators: Vec<ZoneAccumulator> = zones
            .zones
            .iter()
            .map(|zone| ZoneAccumulator::new(zone.key))
            .collect();

        if !zones.zones.is_empty() {
            let mut statement = self.conn.prepare(&format!(
                "SELECT distance_meters,
                        COALESCE(NULLIF(moving_seconds, 0),
                            CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER)),
                        avg_cadence_spm, avg_stride_cm
                 FROM workouts_visible w
                 WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                   AND NOT EXISTS (
                       SELECT 1 FROM workout_local_state s
                       WHERE s.workout_id = w.workout_id
                         AND s.exclude_from_performance = 1)
                   AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
                   AND (avg_cadence_spm IS NOT NULL OR avg_stride_cm IS NOT NULL)"
            ))?;
            let rows =
                statement.query_map(params![start.to_string(), today.to_string()], |row| {
                    Ok((
                        row.get::<_, Option<f64>>(0)?,
                        row.get::<_, Option<i64>>(1)?,
                        row.get::<_, Option<f64>>(2)?,
                        row.get::<_, Option<f64>>(3)?,
                    ))
                })?;
            for row in rows {
                let (distance_m, seconds, cadence, stride) = row?;
                let Some(distance_m) = distance_m.filter(|value| *value > 0.0) else {
                    continue;
                };
                let Some(seconds) = seconds.filter(|value| *value > 0) else {
                    continue;
                };
                let pace = seconds as f64 * 1000.0 / distance_m;
                let Some(index) = pace_zone_index(&zones.zones, pace) else {
                    continue;
                };
                let accumulator = &mut accumulators[index];
                accumulator.workouts += 1;
                let weight = seconds as f64;
                if let Some(cadence) = cadence.filter(|value| value.is_finite() && *value > 0.0) {
                    accumulator.cadence_sum += cadence * weight;
                    accumulator.cadence_weight += weight;
                }
                if let Some(stride) = stride.filter(|value| value.is_finite() && *value > 0.0) {
                    accumulator.stride_sum += stride * weight;
                    accumulator.stride_weight += weight;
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

    fn earliest_run_date(&self) -> Result<Option<NaiveDate>> {
        let earliest: Option<String> = self.conn.query_row(
            &format!(
                "SELECT MIN(date(start_time, 'localtime')) FROM workouts_visible
                 WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})"
            ),
            [],
            |row| row.get(0),
        )?;
        Ok(earliest.and_then(|value| NaiveDate::parse_from_str(&value, "%Y-%m-%d").ok()))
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
                avg_hr: row.get(5)?,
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
                | workout_codec::fields::ALTITUDE,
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
        let metrics = self.daily_metrics_map(start, end)?;
        let sleeps = self.sleep_minutes_map(start, end)?;
        let power_history =
            self.instant_power_history(start - Duration::days(analytics_power_window()), end)?;
        let prior = self.prior_daily_performance(start)?;
        let mut daily_trimp: BTreeMap<String, Option<f64>> = BTreeMap::new();
        for offset in 0..=28 {
            let date = start - Duration::days(28 - offset);
            let key = date.to_string();
            let value = trimp_by_day
                .get(&key)
                .map(|values| {
                    let mut sum = 0.0;
                    let mut any = false;
                    for value in values.iter().flatten() {
                        sum += value;
                        any = true;
                    }
                    any.then_some(sum)
                })
                .unwrap_or_else(|| prior.trimp.get(&key).copied().flatten());
            daily_trimp.insert(key, value);
        }

        self.conn.execute(
            "DELETE FROM daily_performance WHERE date >= ?1",
            [start.to_string()],
        )?;

        let mut state = prior.state;
        if let Some(last_date) = prior.last_date {
            let gap = (start - last_date).num_days() - 1;
            for _ in 0..gap.max(0) {
                state = state.advance(0.0);
            }
        }

        let mut day = start;
        while day <= end {
            let key = day.to_string();
            let trimp_total = trimp_by_day
                .get(&key)
                .map(|values| {
                    let mut sum = 0.0;
                    let mut any = false;
                    for value in values.iter().flatten() {
                        sum += value;
                        any = true;
                    }
                    any.then_some(sum)
                })
                .unwrap_or(Some(0.0));
            state = state.advance(trimp_total.unwrap_or(0.0));
            daily_trimp.insert(key.clone(), trimp_total);

            let previous_day = (day - Duration::days(1)).to_string();
            let previous_trimp = daily_trimp.get(&previous_day).copied().flatten();
            let chronic = chronic_average(&daily_trimp, day);
            let day_metrics = metrics.get(&key).cloned().unwrap_or_default();
            let recovery_score = recovery(RecoveryInput {
                sleep_minutes: sleeps.get(&key).map(|minutes| *minutes as f64),
                sleep_hrv: day_metrics.get("sleep_hrv").copied(),
                hrv_baseline: day_metrics.get("hrv_baseline").copied(),
                resting_hr: day_metrics.get("resting_hr").copied(),
                rhr_baseline: day_metrics.get("rhr_baseline").copied(),
                previous_day_trimp: previous_trimp,
                chronic_daily_trimp: chronic,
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
                    state.form(),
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
        let names = vec![
            "sleep_hrv".to_string(),
            "hrv_baseline".to_string(),
            "resting_hr".to_string(),
            "rhr_baseline".to_string(),
        ];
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
             FROM sleep_sessions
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
    ) -> Result<Vec<(NaiveDate, f64)>> {
        let mut statement = self.conn.prepare(
            "SELECT date(w.start_time, 'localtime'), a.instant_power
             FROM workout_analytics a
             JOIN workouts w ON w.workout_id = a.workout_id
             WHERE a.instant_power IS NOT NULL
               AND date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
             ORDER BY w.start_time",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            Ok((row.get::<_, String>(0)?, row.get::<_, f64>(1)?))
        })?;
        let mut history = Vec::new();
        for row in rows {
            let (day, power) = row?;
            if let Ok(date) = NaiveDate::parse_from_str(&day, "%Y-%m-%d") {
                history.push((date, power));
            }
        }
        Ok(history)
    }

    fn prior_daily_performance(&self, start: NaiveDate) -> Result<PriorPerformance> {
        let mut prior = PriorPerformance::default();
        {
            let mut statement = self.conn.prepare(
                "SELECT date, fitness, fatigue FROM daily_performance
                 WHERE date < ?1 ORDER BY date DESC LIMIT 1",
            )?;
            let row = statement
                .query_row([start.to_string()], |row| {
                    Ok((
                        row.get::<_, String>(0)?,
                        row.get::<_, Option<f64>>(1)?,
                        row.get::<_, Option<f64>>(2)?,
                    ))
                })
                .optional()?;
            if let Some((date, fitness, fatigue)) = row {
                prior.last_date = NaiveDate::parse_from_str(&date, "%Y-%m-%d").ok();
                prior.state = crate::analytics::BanisterState {
                    fitness: fitness.unwrap_or(0.0),
                    fatigue: fatigue.unwrap_or(0.0),
                };
            }
        }
        {
            let mut statement = self.conn.prepare(
                "SELECT date, trimp_total FROM daily_performance
                 WHERE date < ?1 AND date >= ?2 AND trimp_total IS NOT NULL",
            )?;
            let rows = statement.query_map(
                params![start.to_string(), (start - Duration::days(28)).to_string()],
                |row| Ok((row.get::<_, String>(0)?, row.get::<_, f64>(1)?)),
            )?;
            for row in rows {
                let (date, trimp) = row?;
                prior.trimp.insert(date, Some(trimp));
            }
        }
        Ok(prior)
    }

    fn window_stats(&self, start: NaiveDate, end: NaiveDate) -> Result<WindowStats> {
        let start_text = start.to_string();
        let end_text = end.to_string();
        let (workouts, distance, seconds) = self.conn.query_row(
            &format!(
                "SELECT COUNT(*), COALESCE(SUM(distance_meters), 0),
                        COALESCE(SUM(COALESCE(NULLIF(moving_seconds, 0),
                            CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER))), 0)
                 FROM workouts_visible
                 WHERE COALESCE(workout_type_override, workout_type) IN ({RUN_TYPES_SQL})
                   AND date(start_time, 'localtime') BETWEEN ?1 AND ?2"
            ),
            params![start_text, end_text],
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

        let trimp_total: Option<f64> = self.conn.query_row(
            "SELECT SUM(trimp_total) FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND trimp_total IS NOT NULL",
            params![start_text, end_text],
            |row| row.get(0),
        )?;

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

#[derive(Debug)]
struct ZoneAccumulator {
    key: String,
    workouts: i64,
    cadence_sum: f64,
    cadence_weight: f64,
    stride_sum: f64,
    stride_weight: f64,
}

impl ZoneAccumulator {
    fn new(key: &str) -> Self {
        Self {
            key: key.to_string(),
            workouts: 0,
            cadence_sum: 0.0,
            cadence_weight: 0.0,
            stride_sum: 0.0,
            stride_weight: 0.0,
        }
    }

    fn into_stats(self) -> TechnicalZoneStats {
        TechnicalZoneStats {
            key: self.key,
            workouts: self.workouts,
            cadence_spm: (self.cadence_weight > 0.0)
                .then(|| round1(self.cadence_sum / self.cadence_weight)),
            stride_cm: (self.stride_weight > 0.0)
                .then(|| round1(self.stride_sum / self.stride_weight)),
        }
    }
}

#[derive(Debug, Default)]
struct PriorPerformance {
    last_date: Option<NaiveDate>,
    state: crate::analytics::BanisterState,
    trimp: BTreeMap<String, Option<f64>>,
}

fn analytics_power_window() -> i64 {
    crate::analytics::CURRENT_POWER_WINDOW_DAYS as i64
}

fn current_power_for_day(history: &[(NaiveDate, f64)], day: NaiveDate) -> Option<f64> {
    let points: Vec<DatedPower> = history
        .iter()
        .filter(|(date, _)| *date <= day)
        .map(|(date, power)| DatedPower {
            days_ago: (day - *date).num_days() as f64,
            power: *power,
        })
        .collect();
    current_power(&points)
}

fn chronic_average(daily: &BTreeMap<String, Option<f64>>, day: NaiveDate) -> Option<f64> {
    let mut values = Vec::new();
    for offset in 1..=28 {
        let key = (day - Duration::days(offset)).to_string();
        if let Some(Some(value)) = daily.get(&key) {
            values.push(*value);
        }
    }
    (!values.is_empty()).then(|| values.iter().sum::<f64>() / values.len() as f64)
}

fn pace(moving_seconds: f64, distance_m: f64) -> Option<f64> {
    (distance_m > 0.0).then(|| round1(moving_seconds * 1000.0 / distance_m))
}

fn weekly_score(trimp_total: f64, window_days: i64) -> u32 {
    let weeks = (window_days as f64 / 7.0).max(1.0);
    (trimp_total / weeks * crate::analytics::TRIMP_DISPLAY_FACTOR)
        .round()
        .clamp(0.0, 1000.0) as u32
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
