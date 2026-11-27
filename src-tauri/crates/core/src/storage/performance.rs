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
    best_window, predict_time, riegel_exponent, riegel_time, training_paces, vdot, SplitEffort,
    TrainingPaceZone, PERFORMANCE_DISTANCE_10K_M, PERFORMANCE_DISTANCE_5K_M,
    PERFORMANCE_EVIDENCE_DISTANCES_M, PERFORMANCE_WINDOW_DAYS, RACE_DISTANCES_M,
    RIEGEL_DEFAULT_EXPONENT,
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
    /// `race`（成绩跑力）或 `current`（心率当前跑力兜底）。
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
        let today = Local::now().date_naive();
        let current_start = today - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let previous_end = current_start - Duration::days(1);
        let previous_start = previous_end - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let current = select_best_efforts(self.performance_efforts(
            current_start,
            today,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?);
        let previous = select_best_efforts(self.performance_efforts(
            previous_start,
            previous_end,
            &PERFORMANCE_EVIDENCE_DISTANCES_M,
        )?);
        let power = composite_power(&current, today);
        let previous_power = composite_power(&previous, previous_end);
        let exponent = riegel_evidence(&current).then(|| {
            riegel_exponent(
                &current
                    .iter()
                    .map(|effort| (effort.distance_m, effort.duration_seconds as f64))
                    .collect::<Vec<_>>(),
            )
        });
        let predictions = build_predictions(power, &current, exponent, today);
        let confidence = overall_confidence(&current, today).to_string();
        Ok(PerformanceSummary {
            window_days: PERFORMANCE_WINDOW_DAYS,
            power,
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
        let efforts =
            self.performance_efforts(load_start, today, &PERFORMANCE_EVIDENCE_DISTANCES_M)?;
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
            if let Some(value) = composite_power(&best, day) {
                points.push(TrendPoint {
                    date: day.to_string(),
                    value: round1(value),
                });
            }
            day += Duration::days(1);
        }
        Ok(points)
    }

    /// 当前跑力换算的训练配速区间；优先用成绩跑力，没有时用心率当前跑力兜底。
    pub fn training_zones(&self) -> Result<TrainingZones> {
        let performance = self.performance_summary()?;
        if let Some(power) = performance.power {
            return Ok(TrainingZones {
                power: Some(power),
                source: "race".into(),
                zones: training_paces(power),
            });
        }
        let current: Option<f64> = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                [],
                |row| row.get(0),
            )
            .optional()?;
        Ok(TrainingZones {
            power: current,
            source: "current".into(),
            zones: current.map(training_paces).unwrap_or_default(),
        })
    }

    /// 窗口内所有可用成绩：训练分段、整次训练兜底和比赛结果。
    fn performance_efforts(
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
fn select_best_efforts(efforts: Vec<PerformanceEffort>) -> Vec<PerformanceEffort> {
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
fn composite_power(efforts: &[PerformanceEffort], reference: NaiveDate) -> Option<f64> {
    let mut weighted: Vec<(f64, f64)> = Vec::new();
    for effort in efforts {
        let Some(days) = days_ago(&effort.date, reference) else {
            continue;
        };
        let recency = (-days as f64 / POWER_HALF_LIFE_DAYS).exp();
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
    power: Option<f64>,
    efforts: &[PerformanceEffort],
    exponent: Option<f64>,
    today: NaiveDate,
) -> Vec<PerformancePrediction> {
    let exponent = exponent.unwrap_or(RIEGEL_DEFAULT_EXPONENT);
    let mut predictions = Vec::new();
    for target in RACE_DISTANCES_M {
        let target_effort = efforts
            .iter()
            .filter(|effort| (effort.distance_m - target).abs() <= target * 0.01)
            .min_by_key(|effort| effort.duration_seconds);
        let target_days = target_effort.and_then(|effort| days_ago(&effort.date, today));
        let use_target = target_effort.filter(|effort| {
            let days = target_days.unwrap_or(i64::MAX);
            (effort.method == "race" && days <= PERFORMANCE_WINDOW_DAYS)
                || (effort.method != "race" && days <= 90)
        });
        let (seconds, source, confidence) = if let Some(effort) = use_target {
            let days = target_days.unwrap_or(i64::MAX);
            let confidence = if effort.method == "race" {
                if days <= 90 {
                    "high"
                } else {
                    "medium"
                }
            } else if days <= 45 {
                "high"
            } else {
                "medium"
            };
            (
                effort.duration_seconds as f64,
                if effort.method == "race" {
                    "race"
                } else {
                    "recent"
                },
                confidence,
            )
        } else {
            let daniels = power.and_then(|power| predict_time(target, power));
            // 半马、全马最容易因为只拿 5K/10K 成绩外推而偏快，用 Riegel
            // 从最接近的长距离成绩再算一遍，取较慢的那个。
            let riegel = if target >= 21_000.0 {
                efforts
                    .iter()
                    .filter(|effort| effort.distance_m <= target * 1.02)
                    .max_by(|left, right| {
                        left.distance_m
                            .partial_cmp(&right.distance_m)
                            .unwrap_or(std::cmp::Ordering::Equal)
                    })
                    .and_then(|anchor| {
                        riegel_time(
                            anchor.distance_m,
                            anchor.duration_seconds as f64,
                            target,
                            exponent,
                        )
                    })
            } else {
                None
            };
            let seconds = match (daniels, riegel) {
                (Some(daniels), Some(riegel)) => daniels.max(riegel),
                (Some(daniels), None) => daniels,
                (None, Some(riegel)) => riegel,
                (None, None) => continue,
            };
            (seconds, "model", model_confidence(target, efforts, today))
        };
        let band = prediction_band(confidence, source);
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

fn riegel_evidence(efforts: &[PerformanceEffort]) -> bool {
    let mut distances: Vec<f64> = efforts.iter().map(|effort| effort.distance_m).collect();
    distances.sort_by(|left, right| left.partial_cmp(right).unwrap_or(std::cmp::Ordering::Equal));
    distances
        .last()
        .zip(distances.first())
        .is_some_and(|(long, short)| *short > 0.0 && *long / *short >= 1.2)
}

fn overall_confidence(efforts: &[PerformanceEffort], today: NaiveDate) -> &'static str {
    if efforts.is_empty() {
        return "low";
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
    let distinct_dates = efforts
        .iter()
        .map(|effort| effort.date.as_str())
        .collect::<BTreeSet<_>>()
        .len();
    if (recent_race && has_long) || (newest <= 45 && has_long && distinct_dates >= 2) {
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
    if newest <= 45 && has_long_enough && distinct_dates >= 2 {
        "high"
    } else if newest <= 120 {
        "medium"
    } else {
        "low"
    }
}

fn prediction_band(confidence: &str, source: &str) -> f64 {
    if source == "race" {
        return 0.01;
    }
    match confidence {
        "high" => 0.015,
        "medium" => 0.03,
        _ => 0.05,
    }
}

fn days_ago(date: &str, reference: NaiveDate) -> Option<i64> {
    NaiveDate::parse_from_str(date, "%Y-%m-%d")
        .ok()
        .map(|date| (reference - date).num_days().max(0))
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
