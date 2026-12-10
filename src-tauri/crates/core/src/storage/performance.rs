//! 成绩跑力与比赛成绩预测。
//!
//! 证据来自三处：训练分段里的最快窗口、整次训练的平均配速兜底、本地比赛结果。
//! 当前成绩跑力取最近 180 天里各距离最好成绩的近期加权值；预测优先用同距离
//! 近期成绩，没有时用 Daniels VDOT，半马/全马再用 Riegel 模型取较慢值。
//!
//! 和 `analytics::instant_power` 的心率估算并列：成绩跑力只认真实跑出来的
//! 成绩，不依赖心率带和稳定段；没有足够证据时宁可不给，也不拿长距离慢跑的
//! 平均配速冒充。

use super::*;

use crate::analytics::{
    best_window, effective_prediction_power, predict_distance_with_kinematics, predict_time,
    prediction_endurance_exponent, riegel_exponent, training_paces, vdot, PredictionKinematics,
    SplitEffort, TrainingPaceZone, CURRENT_POWER_WINDOW_DAYS, PERFORMANCE_DISTANCE_10K_M,
    PERFORMANCE_DISTANCE_5K_M, PERFORMANCE_EVIDENCE_DISTANCES_M, PERFORMANCE_WINDOW_DAYS,
    RACE_DISTANCES_M, RIEGEL_DEFAULT_EXPONENT,
};

use crate::storage::analytics::TrendPoint;

use chrono::{Duration, Local, NaiveDate};

use serde::Serialize;

use std::collections::{BTreeSet, HashMap};

/// 只有路跑和跑步机参与成绩跑力。越野有爬升，同一条 5K 会慢很多，
/// 混进来会让预测失真。
const RACE_TYPES_SQL: &str = "'run', 'treadmill'";

/// 近期加权综合跑力的半衰期（天）。
const POWER_HALF_LIFE_DAYS: f64 = 60.0;

/// 成绩跑力、对应的最好成绩和比赛预测。
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PerformanceEffort {
    pub distance_m: f64,
    pub duration_seconds: i64,
    pub workout_id: String,
    /// 本机时区的 `YYYY-MM-DD`。
    pub date: String,
    /// 这段成绩对应的 Daniels VDOT。
    pub power: f64,
    /// `race` / `splits` / `whole`。
    pub method: String,
    /// 比赛名称，只有从比赛结果来的成绩才有。
    pub name: Option<String>,
}

/// 一条比赛距离的预测。区间按证据新旧给出，不是成绩保证。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PerformancePrediction {
    pub distance_m: f64,
    pub time_seconds: i64,
    pub pace_sec_per_km: f64,
    pub low_seconds: i64,
    pub high_seconds: i64,
    /// `race` / `recent` / `model`。
    pub source: String,
    /// `high` / `medium` / `low`。
    pub confidence: String,
}

/// 成绩跑力、对应的最佳成绩和比赛预测。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PerformanceSummary {
    pub window_days: i64,
    /// 最近 180 天各距离最好成绩的近期加权值。
    pub power: Option<f64>,
    /// 用于成绩预测的综合有效跑力（融合实时心率跑力与成绩跑力）。
    pub prediction_power: Option<f64>,
    /// 上一个同长度窗口的成绩跑力，用于对比。
    pub previous_power: Option<f64>,
    pub best_5k: Option<PerformanceEffort>,
    pub best_10k: Option<PerformanceEffort>,
    /// 参与综合跑力的最好成绩，按距离从短到长。
    pub efforts: Vec<PerformanceEffort>,
    /// 综合可信度：`high` / `medium` / `low`。
    pub confidence: String,
    /// 个性化 Riegel 指数；证据不足时为 `None`。
    pub riegel_exponent: Option<f64>,
    pub predictions: Vec<PerformancePrediction>,
}

/// 当前跑力对应的训练配速区间。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TrainingZones {
    pub power: Option<f64>,
    /// `race`（含完赛成绩）、`training`（训练成绩）或 `current`（心率跑力）。
    pub source: String,
    pub zones: Vec<TrainingPaceZone>,
}

#[derive(Debug, Clone)]
struct WorkoutEffortSource {
    workout_id: String,
    date: NaiveDate,
    distance_m: Option<f64>,
    duration_seconds: Option<f64>,
}

impl Database {
    /// 最近 180 天的成绩跑力与比赛预测。
    pub fn performance_summary(&self) -> Result<PerformanceSummary> {
        self.performance_summary_ending(Local::now().date_naive())
    }

    /// 只使用截止日及之前的记录，也用于时序回测。
    pub fn performance_summary_ending(&self, today: NaiveDate) -> Result<PerformanceSummary> {
        let current_start = today - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let previous_end = current_start - Duration::days(1);
        let previous_start = previous_end - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let current = select_best_efforts(self.efforts_between(
            current_start,
            today,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?);
        let previous = select_best_efforts(self.efforts_between(
            previous_start,
            previous_end,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?);
        let power = composite_power(&current, today);
        let previous_power = composite_power(&previous, previous_end);
        let current_hr_power = self.latest_current_power_ending(today)?;
        let prediction_power = effective_prediction_power(current_hr_power, power);
        let exponent = confirmed_riegel_exponent(&current);
        let taper = self.taper_reference(today).ok();
        let review_from = today - Duration::days(89);
        let median_decoupling_pct = self
            .running_review(review_from, today)
            .ok()
            .and_then(|review| review.median_decoupling_pct);
        let efforts_longest_m = current
            .iter()
            .map(|effort| effort.distance_m)
            .fold(0.0_f64, f64::max);
        let longest_run_m = self
            .longest_run_meters_between(current_start, today)?
            .max(efforts_longest_m);
        let kinematics = PredictionKinematics {
            base_exponent: exponent.unwrap_or(RIEGEL_DEFAULT_EXPONENT),
            median_decoupling_pct,
            weekly_km: taper
                .and_then(|t| t.baseline_weekly_meters)
                .map(|m| m / 1000.0),
            longest_run_m,
        };
        let predictions = build_predictions(prediction_power, &current, kinematics, today);
        let confidence = overall_confidence(&current, current_hr_power, today).to_string();
        Ok(PerformanceSummary {
            window_days: PERFORMANCE_WINDOW_DAYS,
            power,
            prediction_power,
            previous_power,
            best_5k: find_distance(&current, PERFORMANCE_DISTANCE_5K_M),
            best_10k: find_distance(&current, PERFORMANCE_DISTANCE_10K_M),
            efforts: current,
            confidence,
            riegel_exponent: exponent,
            predictions,
        })
    }

    /// 逐日的成绩跑力：每天取「当天往前 180 天」里的近期加权最好成绩。
    ///
    /// 没有有效成绩的日期不出点，图上就是空的；一旦跑出新的好成绩，曲线会
    /// 在那天抬升。
    pub fn performance_power_trend(&self, window_days: i64) -> Result<Vec<TrendPoint>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let load_start = start - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let efforts = self.efforts_between(load_start, today, &PERFORMANCE_EVIDENCE_DISTANCES_M)?;
        let mut points = Vec::new();
        let mut day = start;
        while day <= today {
            let window_start = day - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
            let current: Vec<PerformanceEffort> = efforts
                .iter()
                .filter(|effort| {
                    NaiveDate::parse_from_str(&effort.date, "%Y-%m-%d")
                        .is_ok_and(|date| date >= window_start && date <= day)
                })
                .cloned()
                .collect();
            let best = select_best_efforts(current);
            // 第一次出现有效成绩后，滚动跑力每天都保留一个点。只画比赛日会把
            // 180 天的窗口压成几个孤点，既看不出保持期，也容易误导趋势。
            if !best.is_empty() {
                if let Some(value) = composite_power(&best, day) {
                    points.push(TrendPoint {
                        date: day.to_string(),
                        value: round1(value),
                    });
                }
            }
            day += Duration::days(1);
        }
        Ok(points)
    }

    /// 当前跑力换算的训练配速区间；优先用成绩跑力，没有时用心率当前跑力兜底。
    pub fn training_zones(&self) -> Result<TrainingZones> {
        self.training_zones_ending(Local::now().date_naive())
    }

    pub(super) fn training_zones_ending(&self, end: NaiveDate) -> Result<TrainingZones> {
        let start = end - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let efforts = select_best_efforts(self.efforts_between(
            start,
            end,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?);
        let performance_power = composite_power(&efforts, end);
        if let Some(power) = performance_power {
            return Ok(TrainingZones {
                power: Some(power),
                source: if efforts.iter().any(|effort| effort.method == "race") {
                    "race"
                } else {
                    "training"
                }
                .into(),
                zones: training_paces(power),
            });
        }
        let current: Option<f64> = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE date <= ?1 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                [end.to_string()],
                |row| row.get(0),
            )
            .optional()?;
        Ok(TrainingZones {
            power: current,
            source: "current".into(),
            zones: current.map(training_paces).unwrap_or_default(),
        })
    }

    /// 库里全部可用成绩：训练分段、整次训练兜底和比赛结果，带日期。
    ///
    /// 供时序回测等外部分析取数：不设时间窗口，从最早一条到今天。
    pub fn performance_efforts(&self) -> Result<Vec<PerformanceEffort>> {
        let earliest = NaiveDate::from_yo_opt(1970, 1).expect("epoch date is valid");
        self.efforts_between(
            earliest,
            Local::now().date_naive(),
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )
    }

    /// 窗口内所有可用成绩：训练分段、整次训练兜底和比赛结果。
    pub(super) fn efforts_between(
        &self,
        start: NaiveDate,
        end: NaiveDate,
        targets: &[f64],
    ) -> Result<Vec<PerformanceEffort>> {
        let mut efforts = self.training_efforts(start, end, targets)?;
        efforts.extend(self.race_efforts(start, end)?);
        Ok(merge_efforts(efforts))
    }

    fn training_efforts(
        &self,
        start: NaiveDate,
        end: NaiveDate,
        targets: &[f64],
    ) -> Result<Vec<PerformanceEffort>> {
        let start_text = start.to_string();
        let end_text = end.to_string();
        let workouts = self.performance_workouts(&start_text, &end_text)?;
        if workouts.is_empty() {
            return Ok(Vec::new());
        }
        let mut splits: HashMap<String, Vec<SplitEffort>> = HashMap::new();
        {
            let mut statement = self.conn.prepare(&format!(
                "SELECT s.workout_id, s.distance_m, s.duration_seconds, s.partial
                 FROM workout_splits s
                 JOIN workouts_visible w ON w.workout_id = s.workout_id
                 WHERE COALESCE(w.workout_type_override, w.workout_type) IN ({RACE_TYPES_SQL})
                   AND date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
                 ORDER BY s.workout_id, s.split_index"
            ))?;
            let rows = statement.query_map(params![start_text, end_text], |row| {
                Ok((
                    row.get::<_, String>(0)?,
                    SplitEffort {
                        distance_m: row.get(1)?,
                        duration_seconds: row.get(2)?,
                        partial: row.get::<_, i64>(3)? != 0,
                    },
                ))
            })?;
            for row in rows {
                let (workout_id, split) = row?;
                splits.entry(workout_id).or_default().push(split);
            }
        }

        let mut efforts = Vec::new();
        for workout in workouts {
            let workout_splits = splits.get(&workout.workout_id);
            let mut found = vec![false; targets.len()];
            if let Some(workout_splits) = workout_splits {
                for (index, target) in targets.iter().copied().enumerate() {
                    let Some((_, seconds)) = best_window(workout_splits, target) else {
                        continue;
                    };
                    if let Some(effort) = make_effort(&workout, target, seconds, "splits") {
                        efforts.push(effort);
                        found[index] = true;
                    }
                }
            }
            // 没有分段（旧库、手动导入）或分段不足以覆盖某个距离时，用整次
            // 训练的平均配速兜底；只接受距离和目标很接近的训练，避免拿
            // 20 公里长距离估算 5K。
            let (Some(distance), Some(seconds)) = (workout.distance_m, workout.duration_seconds)
            else {
                continue;
            };
            for (index, target) in targets.iter().copied().enumerate() {
                if found[index] {
                    continue;
                }
                if !(target..=target * 1.15).contains(&distance) {
                    continue;
                }
                if let Some(effort) =
                    make_effort(&workout, target, seconds * target / distance, "whole")
                {
                    efforts.push(effort);
                }
            }
        }
        Ok(efforts)
    }

    fn latest_current_power_ending(&self, end: NaiveDate) -> Result<Option<f64>> {
        let start = (end - Duration::days(CURRENT_POWER_WINDOW_DAYS as i64 - 1)).to_string();
        self.conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                params![start, end.to_string()],
                |row| row.get(0),
            )
            .optional()
            .map_err(Into::into)
    }

    fn race_efforts(&self, start: NaiveDate, end: NaiveDate) -> Result<Vec<PerformanceEffort>> {
        let mut statement = self.conn.prepare(
            "SELECT id, name, race_date, distance_m, result_seconds
             FROM races
             WHERE sport = 'running'
               AND result_seconds IS NOT NULL
               AND distance_m IS NOT NULL
               AND race_date BETWEEN ?1 AND ?2",
        )?;
        let rows = statement.query_map(params![start.to_string(), end.to_string()], |row| {
            Ok((
                row.get::<_, i64>(0)?,
                row.get::<_, String>(1)?,
                row.get::<_, String>(2)?,
                row.get::<_, f64>(3)?,
                row.get::<_, i64>(4)?,
            ))
        })?;
        let mut efforts = Vec::new();
        for row in rows {
            let (id, name, date, distance_m, seconds) = row?;
            if seconds <= 0 || distance_m <= 0.0 {
                continue;
            }
            if let Some(power) = vdot(distance_m, seconds as f64) {
                efforts.push(PerformanceEffort {
                    distance_m,
                    duration_seconds: seconds,
                    workout_id: format!("race-{id}"),
                    date,
                    power,
                    method: "race".into(),
                    name: Some(name),
                });
            }
        }
        Ok(efforts)
    }

    fn performance_workouts(&self, start: &str, end: &str) -> Result<Vec<WorkoutEffortSource>> {
        let mut statement = self.conn.prepare(&format!(
            "SELECT workout_id, date(start_time, 'localtime'), distance_meters,
                    COALESCE(NULLIF(moving_seconds, 0),
                        CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER))
             FROM workouts_visible w
             WHERE COALESCE(workout_type_override, workout_type) IN ({RACE_TYPES_SQL})
               AND NOT EXISTS (
                   SELECT 1 FROM workout_local_state s
                   WHERE s.workout_id = w.workout_id
                     AND s.exclude_from_performance = 1)
               AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
             ORDER BY start_time"
        ))?;
        let rows = statement.query_map(params![start, end], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, String>(1)?,
                row.get::<_, Option<f64>>(2)?,
                row.get::<_, Option<f64>>(3)?,
            ))
        })?;
        let mut workouts = Vec::new();
        for row in rows {
            let (workout_id, date, distance_m, duration_seconds) = row?;
            let Ok(date) = NaiveDate::parse_from_str(&date, "%Y-%m-%d") else {
                continue;
            };
            workouts.push(WorkoutEffortSource {
                workout_id,
                date,
                distance_m,
                duration_seconds,
            });
        }
        Ok(workouts)
    }

    fn longest_run_meters_between(&self, start: NaiveDate, end: NaiveDate) -> Result<f64> {
        let (from, to) = (start.to_string(), end.to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
        let meters: Option<f64> = self.conn.query_row(
            "SELECT MAX(distance_meters) FROM workouts_visible w
             WHERE start_time >= ?3 AND start_time < ?4
               AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(workout_type_override, workout_type) IN ('run', 'treadmill', 'trail_running')
               AND NOT EXISTS (
                   SELECT 1 FROM workout_local_state s
                   WHERE s.workout_id = w.workout_id
                     AND s.exclude_from_performance = 1)
               AND distance_meters > 0",
            params![from, to, lower, upper],
            |row| row.get(0),
        )?;
        Ok(meters.filter(|m| m.is_finite() && *m > 0.0).unwrap_or(0.0))
    }
}

/// 合并训练成绩和比赛成绩。同一天、同一距离只留一条，比赛结果优先。
fn merge_efforts(mut efforts: Vec<PerformanceEffort>) -> Vec<PerformanceEffort> {
    efforts.sort_by(|left, right| {
        let left_race = left.method == "race";
        let right_race = right.method == "race";
        right_race
            .cmp(&left_race)
            .then_with(|| left.date.cmp(&right.date))
            .then_with(|| {
                left.distance_m
                    .partial_cmp(&right.distance_m)
                    .unwrap_or(std::cmp::Ordering::Equal)
            })
            .then_with(|| left.duration_seconds.cmp(&right.duration_seconds))
    });
    let mut merged: Vec<PerformanceEffort> = Vec::new();
    for effort in efforts {
        let duplicate = merged.iter().any(|existing| {
            existing.date == effort.date && (existing.distance_m - effort.distance_m).abs() < 1.0
        });
        if !duplicate {
            merged.push(effort);
        }
    }
    merged
}

/// 每个距离只留最快的一次，按距离从短到长排列。
pub(super) fn select_best_efforts(efforts: Vec<PerformanceEffort>) -> Vec<PerformanceEffort> {
    let mut best: Vec<PerformanceEffort> = Vec::new();
    for effort in efforts {
        if let Some(existing) = best
            .iter_mut()
            .find(|existing| (existing.distance_m - effort.distance_m).abs() < 1.0)
        {
            let faster = effort.duration_seconds < existing.duration_seconds;
            let same_but_race = effort.duration_seconds == existing.duration_seconds
                && effort.method == "race"
                && existing.method != "race";
            if faster || same_but_race {
                *existing = effort;
            }
        } else {
            best.push(effort);
        }
    }
    best.sort_by(|left, right| {
        left.distance_m
            .partial_cmp(&right.distance_m)
            .unwrap_or(std::cmp::Ordering::Equal)
    });
    best
}

fn make_effort(
    workout: &WorkoutEffortSource,
    distance_m: f64,
    seconds: f64,
    method: &str,
) -> Option<PerformanceEffort> {
    if !seconds.is_finite() || seconds <= 0.0 {
        return None;
    }
    let power = vdot(distance_m, seconds)?;
    Some(PerformanceEffort {
        distance_m,
        duration_seconds: seconds.round() as i64,
        workout_id: workout.workout_id.clone(),
        date: workout.date.to_string(),
        power,
        method: method.into(),
        name: None,
    })
}

/// 近期加权综合跑力：按证据权重取加权中位数，避免单个短距离快窗口把跑力拉高。
///
/// 每个距离最好的一次成绩拿到一个权重：越近越高，5K–10K 最可靠，3K 和全马
/// 适当降权。取中位数而不是平均，一两次异常快/慢不会改变整体水平。
pub(super) fn composite_power(efforts: &[PerformanceEffort], reference: NaiveDate) -> Option<f64> {
    let mut weighted: Vec<(f64, f64)> = Vec::new();
    for effort in efforts {
        let Some(days) = days_ago(&effort.date, reference) else {
            continue;
        };
        let recency = (-days as f64 / POWER_HALF_LIFE_DAYS).exp2();
        let reliability = match effort.distance_m {
            distance if distance < PERFORMANCE_DISTANCE_5K_M => 0.5,
            distance if distance < PERFORMANCE_DISTANCE_10K_M => 0.9,
            distance if distance <= 15_000.0 => 1.0,
            distance if distance <= 21_097.5 => 0.9,
            _ => 0.8,
        };
        let weight = recency * reliability;
        if weight > 0.0 {
            weighted.push((effort.power, weight));
        }
    }
    if weighted.is_empty() {
        return None;
    }
    weighted.sort_by(|left, right| {
        left.0
            .partial_cmp(&right.0)
            .unwrap_or(std::cmp::Ordering::Equal)
    });
    let total: f64 = weighted.iter().map(|(_, weight)| *weight).sum();
    let mut accumulated = 0.0;
    for (power, weight) in &weighted {
        accumulated += weight;
        if accumulated >= total / 2.0 {
            return Some(round1(*power));
        }
    }
    weighted.last().map(|(power, _)| round1(*power))
}

fn build_predictions(
    prediction_power: Option<f64>,
    efforts: &[PerformanceEffort],
    kinematics: PredictionKinematics,
    today: NaiveDate,
) -> Vec<PerformancePrediction> {
    let Some(pred_power) = prediction_power else {
        return Vec::new();
    };
    let effective_exponent = prediction_endurance_exponent(kinematics);
    let source = if !efforts.is_empty() {
        "power"
    } else {
        "model"
    };
    let mut predictions = Vec::new();
    for target in RACE_DISTANCES_M {
        let Some(daniels) = predict_time(target, pred_power) else {
            continue;
        };
        let Some(seconds) = predict_distance_with_kinematics(target, pred_power, kinematics) else {
            continue;
        };
        let spread = if seconds > 0.0 && target > 10_500.0 {
            let pure_riegel = predict_time(10_000.0, pred_power)
                .map(|t10| t10 * (target / 10_000.0).powf(effective_exponent))
                .unwrap_or(seconds);
            ((daniels - pure_riegel).abs() / seconds).min(0.25)
        } else {
            0.0
        };
        let longest = kinematics.longest_run_m.max(
            efforts
                .iter()
                .map(|effort| effort.distance_m)
                .fold(0.0_f64, f64::max),
        );
        let extrapolation = if longest <= 0.0 {
            0.025
        } else if target / longest >= 1.5 {
            0.02
        } else {
            0.0
        };
        let confidence = model_confidence(target, efforts, today);
        let band = prediction_band(confidence, source, spread, extrapolation);
        let low_seconds = (seconds * (1.0 - band)).round() as i64;
        let high_seconds = (seconds * (1.0 + band)).round() as i64;
        predictions.push(PerformancePrediction {
            distance_m: target,
            time_seconds: seconds.round() as i64,
            pace_sec_per_km: round1(seconds * 1000.0 / target),
            low_seconds,
            high_seconds,
            source: source.into(),
            confidence: confidence.into(),
        });
    }
    predictions
}

fn find_distance(efforts: &[PerformanceEffort], distance_m: f64) -> Option<PerformanceEffort> {
    efforts
        .iter()
        .find(|effort| (effort.distance_m - distance_m).abs() < 1.0)
        .cloned()
}

fn confirmed_riegel_exponent(efforts: &[PerformanceEffort]) -> Option<f64> {
    let races: Vec<_> = efforts
        .iter()
        .filter(|effort| effort.method == "race")
        .collect();
    // 同一节课的短分段和整次成绩共用运动员状态，也没有两次独立的赛跑努力。
    let independent_distances = races.iter().enumerate().any(|(index, first)| {
        races[index + 1..].iter().any(|second| {
            first.date != second.date
                && first.distance_m.max(second.distance_m)
                    >= first.distance_m.min(second.distance_m) * 1.2
        })
    });
    independent_distances.then(|| {
        riegel_exponent(
            &races
                .iter()
                .map(|effort| (effort.distance_m, effort.duration_seconds as f64))
                .collect::<Vec<_>>(),
        )
    })
}

fn overall_confidence(
    efforts: &[PerformanceEffort],
    current_power: Option<f64>,
    today: NaiveDate,
) -> &'static str {
    if efforts.is_empty() {
        return if current_power.is_some() {
            "medium"
        } else {
            "low"
        };
    }
    let newest = efforts
        .iter()
        .filter_map(|effort| days_ago(&effort.date, today))
        .min()
        .unwrap_or(i64::MAX);
    let has_long = efforts.iter().any(|effort| effort.distance_m >= 10_000.0);
    let recent_race = efforts.iter().any(|effort| {
        effort.method == "race" && days_ago(&effort.date, today).is_some_and(|days| days <= 120)
    });
    if recent_race && has_long {
        "high"
    } else if newest <= 120 {
        "medium"
    } else {
        "low"
    }
}

fn model_confidence(target: f64, efforts: &[PerformanceEffort], today: NaiveDate) -> &'static str {
    if efforts.is_empty() {
        return "low";
    }
    let newest = efforts
        .iter()
        .filter_map(|effort| days_ago(&effort.date, today))
        .min()
        .unwrap_or(i64::MAX);
    let has_long_enough = efforts
        .iter()
        .any(|effort| effort.distance_m >= target * 0.7);
    let distinct_dates = efforts
        .iter()
        .map(|effort| effort.date.as_str())
        .collect::<BTreeSet<_>>()
        .len();
    let race_dates = efforts
        .iter()
        .filter(|effort| effort.method == "race")
        .map(|effort| effort.date.as_str())
        .collect::<BTreeSet<_>>()
        .len();
    if newest <= 45 && has_long_enough && race_dates >= 2 {
        "high"
    } else if newest <= 120 && (target < 21_000.0 || has_long_enough || distinct_dates >= 2) {
        "medium"
    } else {
        "low"
    }
}

fn prediction_band(confidence: &str, source: &str, model_spread: f64, extrapolation: f64) -> f64 {
    if source == "race" {
        return 0.01;
    }
    let base = match confidence {
        "high" => 0.015,
        "medium" => 0.03,
        _ => 0.05,
    };
    // 两个模型分歧越大、 extrapolation 越远，区间越宽；但保留上限，避免
    // 「预测」变成没有信息量的大范围。同距离近期成绩不经过这里。
    (base + model_spread.max(0.0) * 0.5 + extrapolation.max(0.0)).min(0.12)
}

fn days_ago(date: &str, reference: NaiveDate) -> Option<i64> {
    NaiveDate::parse_from_str(date, "%Y-%m-%d")
        .ok()
        .map(|date| (reference - date).num_days().max(0))
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

/// 一个距离的回测汇总。
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BacktestRow {
    pub distance_m: f64,
    /// 参与汇总的预测-实际对数。
    pub samples: i64,
    /// 平均绝对误差（百分比）。
    pub mean_absolute_error_pct: f64,
    /// 平均带符号误差（百分比）：正表示预测比实际慢。
    pub mean_signed_error_pct: f64,
    /// 误差落在 ±3% 内的比例（百分比）。
    pub within_3_pct: f64,
    /// 误差落在 ±5% 内的比例（百分比）。
    pub within_5_pct: f64,
}

/// 成绩预测的走前验证（walk-forward）报告。没有任何可用证据时为空。
#[derive(Debug, Clone, PartialEq, Serialize, Default)]
#[serde(rename_all = "camelCase")]
pub struct BacktestReport {
    pub rows: Vec<BacktestRow>,
}

/// 对成绩预测做严格的走前验证。
///
/// 对每条成绩：只用它日期**之前**、且落在其前 180 天窗口内的证据构建预测，
/// 再与实际成绩比较，误差 = (预测 − 实际) / 实际。任何一步都看不到「未来」，
/// 之后新加的成绩不会改变更早的预测行。证据撑不起某个距离时该距离不出现。
pub fn backtest(efforts: &[PerformanceEffort]) -> BacktestReport {
    let mut dated: Vec<(NaiveDate, &PerformanceEffort)> = efforts
        .iter()
        .filter_map(|effort| {
            NaiveDate::parse_from_str(&effort.date, "%Y-%m-%d")
                .ok()
                .map(|date| (date, effort))
        })
        .collect();
    dated.sort_by_key(|left| left.0);

    let mut rows = Vec::new();
    for target in PERFORMANCE_EVIDENCE_DISTANCES_M {
        let mut errors: Vec<f64> = Vec::new();
        for (date, effort) in &dated {
            if (effort.distance_m - target).abs() > target * 0.01 || effort.duration_seconds <= 0 {
                continue;
            }
            let Some(predicted) = predicted_seconds_for(*date, target, &dated) else {
                continue;
            };
            errors.push(
                (predicted - effort.duration_seconds) as f64 / effort.duration_seconds as f64,
            );
        }
        if !errors.is_empty() {
            rows.push(summarize_backtest_errors(target, &errors));
        }
    }
    BacktestReport { rows }
}

/// 只用 `at` 之前的证据预测 `target` 距离的成绩（秒）。
///
/// 四个比赛距离走 [`build_predictions`]（含同距离近期成绩与 Riegel 保守化）；
/// 3K / 15K 没有现成的预测行，用同一套综合跑力走 Daniels 模型。
fn predicted_seconds_for(
    at: NaiveDate,
    target: f64,
    dated: &[(NaiveDate, &PerformanceEffort)],
) -> Option<i64> {
    let window_start = at - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
    let prior: Vec<PerformanceEffort> = dated
        .iter()
        .filter(|(date, _)| *date < at && *date >= window_start)
        .map(|(_, effort)| (*effort).clone())
        .collect();
    if prior.is_empty() {
        return None;
    }
    let best = select_best_efforts(prior);
    let power = composite_power(&best, at)?;
    let kinematics = PredictionKinematics {
        base_exponent: confirmed_riegel_exponent(&best).unwrap_or(RIEGEL_DEFAULT_EXPONENT),
        longest_run_m: best
            .iter()
            .map(|effort| effort.distance_m)
            .fold(0.0_f64, f64::max),
        ..PredictionKinematics::default()
    };
    predict_distance_with_kinematics(target, power, kinematics)
        .map(|seconds| seconds.round() as i64)
}

fn summarize_backtest_errors(distance_m: f64, errors: &[f64]) -> BacktestRow {
    let count = errors.len() as f64;
    let mean_absolute = errors.iter().map(|error| error.abs()).sum::<f64>() / count;
    let mean_signed = errors.iter().sum::<f64>() / count;
    let within = |tolerance: f64| {
        errors
            .iter()
            .filter(|error| error.abs() <= tolerance)
            .count() as f64
            / count
            * 100.0
    };
    BacktestRow {
        distance_m,
        samples: errors.len() as i64,
        mean_absolute_error_pct: round1(mean_absolute * 100.0),
        mean_signed_error_pct: round1(mean_signed * 100.0),
        within_3_pct: round1(within(0.03)),
        within_5_pct: round1(within(0.05)),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn prediction_band_widens_with_model_disagreement_and_extrapolation() {
        assert!(
            prediction_band("high", "model", 0.0, 0.0) < prediction_band("high", "model", 0.1, 0.0)
        );
        assert!(
            prediction_band("high", "model", 0.0, 0.0)
                < prediction_band("high", "model", 0.0, 0.02)
        );
        assert_eq!(prediction_band("high", "race", 0.2, 0.02), 0.01);
        assert!(prediction_band("low", "model", 0.25, 0.02) <= 0.12);
    }

    /// 合成成绩：数值都是虚构的，距离与时间彼此等效（同一 VDOT）。
    fn effort(
        distance_m: f64,
        duration_seconds: i64,
        date: &str,
        method: &str,
    ) -> PerformanceEffort {
        PerformanceEffort {
            distance_m,
            duration_seconds,
            workout_id: format!("w-{date}-{distance_m}"),
            date: date.into(),
            power: vdot(distance_m, duration_seconds as f64).unwrap_or(50.0),
            method: method.into(),
            name: None,
        }
    }

    fn row_for(report: &BacktestReport, distance_m: f64) -> &BacktestRow {
        report
            .rows
            .iter()
            .find(|row| (row.distance_m - distance_m).abs() < 1.0)
            .expect("distance row")
    }

    #[test]
    fn backtest_predicts_a_constant_athlete_within_tolerance() {
        // 同一水平的 5K 20:00 和 10K 41:30（合成数值）。
        let efforts = [
            effort(5_000.0, 1_200, "2026-01-01", "race"),
            effort(10_000.0, 2_490, "2026-02-01", "race"),
        ];
        let report = backtest(&efforts);
        // 5K 在它自己的日期之前没有可用证据，跳过；10K 用 1 月的 5K 预测。
        assert_eq!(report.rows.len(), 1);
        let ten_k = row_for(&report, 10_000.0);
        assert_eq!(ten_k.samples, 1);
        assert!(
            ten_k.mean_absolute_error_pct < 2.0,
            "constant athlete should be predicted tightly: {ten_k:?}"
        );
        assert!(ten_k.mean_signed_error_pct.abs() < 2.0);
        assert_eq!(ten_k.within_3_pct, 100.0);
    }

    #[test]
    fn backtest_flags_slow_predictions_for_an_improving_athlete() {
        let efforts = [
            effort(10_000.0, 3_000, "2026-01-01", "race"),
            effort(10_000.0, 2_700, "2026-02-15", "race"),
        ];
        let report = backtest(&efforts);
        let ten_k = row_for(&report, 10_000.0);
        assert_eq!(ten_k.samples, 1);
        // 在变快的运动员身上，用旧成绩外推会预测偏慢：带符号误差为正。
        assert!(
            ten_k.mean_signed_error_pct > 5.0,
            "improving athlete should show slow predictions: {ten_k:?}"
        );
    }

    #[test]
    fn backtest_never_looks_ahead() {
        let early = [
            effort(5_000.0, 1_200, "2026-01-01", "race"),
            effort(10_000.0, 2_490, "2026-02-01", "race"),
        ];
        let mut with_later = early.to_vec();
        // 3 月一场明显更快的 8K：如果回测偷看了未来，2 月的 10K 预测就会变。
        // 8K 不属于任何被回测的距离，所以报告应当一字不差。
        with_later.push(effort(8_000.0, 1_800, "2026-03-01", "race"));
        assert_eq!(backtest(&early), backtest(&with_later));
    }

    #[test]
    fn backtest_on_empty_or_unusable_input_is_an_empty_report() {
        assert!(backtest(&[]).rows.is_empty());
        let single = [effort(5_000.0, 1_200, "2026-01-01", "race")];
        assert!(
            backtest(&single).rows.is_empty(),
            "no prior state to predict from"
        );
    }
}
