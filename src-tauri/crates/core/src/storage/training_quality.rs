//! 训练质量与课表复盘。
//!
//! 质量分复用 [`crate::analytics::quality`] 的纯函数；这里只负责把数据库里
//! 真实存在的计划、运动、负荷、恢复和用户自评组装成输入。缺失分量不补零。

use super::*;

use crate::analytics::{score_quality, QualityInput, QualityScore};

use chrono::{Duration, NaiveDate};
use rusqlite::OptionalExtension;
use serde::Serialize;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutQuality {
    pub workout_id: String,
    pub date: String,
    pub planned_name: Option<String>,
    pub completion: Option<f64>,
    pub completion_basis: Option<&'static str>,
    pub pace_cv: Option<f64>,
    pub load_ratio: Option<f64>,
    pub recovery_score: Option<i64>,
    pub feedback_rating: Option<u8>,
    /// `main_set` / `whole_run` / `interval_plan` / `variable_session` / `unavailable`。
    pub pace_cv_basis: &'static str,
    pub main_set_splits: i64,
    pub split_segments: Vec<WorkoutSplitSegment>,
    pub quality: QualityScore,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutSplitSegment {
    pub index: i32,
    /// `warmup` / `main` / `cooldown` / `unlabeled`。
    pub segment: &'static str,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PlanReviewDay {
    pub date: String,
    pub verdict: &'static str,
    pub planned_name: Option<String>,
    pub actual_workout_ids: Vec<String>,
    pub completion: Option<f64>,
    pub quality_score: Option<u8>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PlanReview {
    pub from: String,
    pub to: String,
    pub planned_days: i64,
    pub completed_days: i64,
    pub missed_days: i64,
    pub partial_days: i64,
    pub unverified_days: i64,
    pub extra_days: i64,
    pub completion_rate: Option<f64>,
    pub volume_completion: Option<f64>,
    pub average_quality: Option<f64>,
    pub score: Option<u8>,
    pub grade: &'static str,
    pub confidence: &'static str,
    pub insights: Vec<&'static str>,
    pub suggestions: Vec<&'static str>,
    pub days: Vec<PlanReviewDay>,
}

#[derive(Debug, Clone)]
struct QualityWorkout {
    sport: String,
    meters: Option<f64>,
    seconds: Option<u64>,
    avg_hr: Option<f64>,
    training_load: Option<f64>,
}

#[derive(Debug, Clone)]
struct QualitySplit {
    index: i32,
    distance_m: f64,
    duration_seconds: i64,
    partial: bool,
    pace_sec_per_km: Option<f64>,
}

/// Give planned sessions a small allowance for device timing and distance differences.
const MIN_PLAN_COMPLETION: f64 = 0.9;

fn coefficient_of_variation(values: &[f64]) -> Option<f64> {
    if values.len() < 2 {
        return None;
    }
    let mean = values.iter().sum::<f64>() / values.len() as f64;
    if !mean.is_finite() || mean <= 0.0 {
        return None;
    }
    let variance = values
        .iter()
        .map(|value| (value - mean).powi(2))
        .sum::<f64>()
        / values.len() as f64;
    Some(variance.sqrt() / mean)
}

fn evaluate_splits(
    splits: &[QualitySplit],
    planned: Option<&super::plan_adherence::PlannedDay>,
) -> (Option<f64>, &'static str, i64, Vec<WorkoutSplitSegment>) {
    let Some(planned) = planned else {
        let segments: Vec<WorkoutSplitSegment> = splits
            .iter()
            .map(|split| WorkoutSplitSegment {
                index: split.index,
                segment: "unlabeled",
            })
            .collect();
        let paces: Vec<f64> = splits
            .iter()
            .filter(|split| !split.partial)
            .filter_map(|split| split.pace_sec_per_km)
            .collect();
        let cv = coefficient_of_variation(&paces);
        // 没有计划时，高波动可能是间歇、法特莱克或配速失控，证据不足以区分。
        // 不因为「看起来不稳」就扣分；只有低波动整跑才用配速稳定项。
        if cv.is_some_and(|value| value > 0.08) {
            return (None, "variable_session", 0, segments);
        }
        let basis = if cv.is_some() {
            "whole_run"
        } else {
            "unavailable"
        };
        return (cv, basis, 0, segments);
    };

    let total_seconds: i64 = splits
        .iter()
        .map(|split| split.duration_seconds.max(0))
        .sum();
    let total_meters: f64 = splits.iter().map(|split| split.distance_m.max(0.0)).sum();
    let use_seconds = planned.seconds.is_some_and(|seconds| seconds > 0) && total_seconds > 0;
    let use_meters =
        !use_seconds && planned.meters.is_some_and(|meters| meters > 0) && total_meters > 0.0;
    if !use_seconds && !use_meters {
        let segments: Vec<WorkoutSplitSegment> = splits
            .iter()
            .map(|split| WorkoutSplitSegment {
                index: split.index,
                segment: "unlabeled",
            })
            .collect();
        let basis = if planned.has_interval {
            "interval_plan"
        } else {
            "unavailable"
        };
        return (None, basis, 0, segments);
    }

    let total = if use_seconds {
        total_seconds as f64
    } else {
        total_meters
    };
    let warmup = if use_seconds {
        planned.warmup_seconds as f64
    } else {
        planned.warmup_meters as f64
    };
    let cooldown = if use_seconds {
        planned.cooldown_seconds as f64
    } else {
        planned.cooldown_meters as f64
    };
    let segmented = warmup > 0.0 || cooldown > 0.0;
    let mut elapsed = 0.0;
    let mut segments = Vec::with_capacity(splits.len());
    let mut main_paces = Vec::new();
    let mut main_set_splits = 0i64;
    for split in splits {
        let length = if use_seconds {
            split.duration_seconds.max(0) as f64
        } else {
            split.distance_m.max(0.0)
        };
        let midpoint = elapsed + length / 2.0;
        elapsed += length;
        let segment = if !segmented || midpoint < warmup {
            if segmented && midpoint < warmup {
                "warmup"
            } else {
                "main"
            }
        } else if midpoint > total - cooldown {
            "cooldown"
        } else {
            "main"
        };
        segments.push(WorkoutSplitSegment {
            index: split.index,
            segment,
        });
        if segment == "main" && !split.partial {
            if let Some(pace) = split.pace_sec_per_km {
                main_paces.push(pace);
                main_set_splits += 1;
            }
        }
    }

    if planned.has_interval {
        return (None, "interval_plan", main_set_splits, segments);
    }
    let cv = coefficient_of_variation(&main_paces);
    let basis = if cv.is_none() {
        "unavailable"
    } else if segmented {
        "main_set"
    } else {
        "whole_run"
    };
    (cv, basis, main_set_splits, segments)
}

fn completion_ratio(
    planned_seconds: Option<u64>,
    planned_meters: Option<u64>,
    actual_seconds: Option<u64>,
    actual_meters: Option<f64>,
) -> (Option<f64>, Option<&'static str>) {
    if let (Some(plan), Some(actual)) = (planned_seconds, actual_seconds) {
        if plan > 0 {
            return (Some(actual as f64 / plan as f64), Some("duration"));
        }
    }
    if let (Some(plan), Some(actual)) = (planned_meters, actual_meters) {
        if plan > 0 && actual.is_finite() && actual >= 0.0 {
            return (Some(actual / plan as f64), Some("distance"));
        }
    }
    (None, None)
}

impl Database {
    pub fn workout_quality(&self, workout_id: &str) -> Result<Option<WorkoutQuality>> {
        let row = self
            .conn
            .query_row(
                "SELECT date(start_time,'localtime'),COALESCE(workout_type_override,workout_type),
                        distance_meters,
                        COALESCE(NULLIF(moving_seconds,0),
                            CAST(ROUND((julianday(end_time)-julianday(start_time))*86400) AS INTEGER)),
                        avg_hr,training_load
                   FROM workouts_visible WHERE workout_id=?1",
                [workout_id],
                |row| {
                    Ok((
                        row.get::<_, String>(0)?,
                        QualityWorkout {
                            sport: row.get(1)?,
                            meters: row.get(2)?,
                            seconds: row.get::<_, Option<i64>>(3)?.map(|value| value.max(0) as u64),
                            avg_hr: row.get(4)?,
                            training_load: row.get(5)?,
                        },
                    ))
                },
            )
            .optional()?;
        let Some((date_text, workout)) = row else {
            return Ok(None);
        };
        let Ok(date) = NaiveDate::parse_from_str(&date_text, "%Y-%m-%d") else {
            return Ok(None);
        };
        let planned = self
            .plan_adherence(date, date)?
            .into_iter()
            .next()
            .and_then(|day| day.planned)
            .filter(|planned| {
                super::plan_adherence::compatible_sport(planned.sport, &workout.sport)
            });
        let (completion, completion_basis) = planned.as_ref().map_or((None, None), |planned| {
            completion_ratio(
                planned.seconds,
                planned.meters,
                workout.seconds,
                workout.meters,
            )
        });

        let mut statement = self.conn.prepare(
            "SELECT split_index,distance_m,duration_seconds,partial,pace_min_per_km * 60.0
             FROM workout_splits WHERE workout_id=?1 ORDER BY split_index",
        )?;
        let splits = statement
            .query_map([workout_id], |row| {
                Ok(QualitySplit {
                    index: row.get(0)?,
                    distance_m: row.get(1)?,
                    duration_seconds: row.get(2)?,
                    partial: row.get::<_, i64>(3)? != 0,
                    pace_sec_per_km: row.get::<_, Option<f64>>(4)?,
                })
            })?
            .collect::<rusqlite::Result<Vec<_>>>()?;
        let (pace_cv, pace_cv_basis, main_set_splits, split_segments) =
            evaluate_splits(&splits, planned.as_ref());

        let trimp: Option<f64> = self
            .conn
            .query_row(
                "SELECT trimp FROM workout_analytics WHERE workout_id=?1",
                [workout_id],
                |row| row.get::<_, Option<f64>>(0),
            )
            .optional()?
            .flatten();
        let load_ratio = self.quality_load_ratio(date, workout.training_load, trimp)?;
        let recovery_score: Option<i64> = self
            .conn
            .query_row(
                "SELECT recovery_score FROM daily_performance WHERE date=?1",
                [date.to_string()],
                |row| row.get::<_, Option<i64>>(0),
            )
            .optional()?
            .flatten();
        let feedback_rating: Option<u8> = self
            .conn
            .query_row(
                "SELECT rating FROM workout_feedback WHERE workout_id=?1 AND state='rated'",
                [workout_id],
                |row| {
                    row.get::<_, Option<i64>>(0)
                        .map(|value| value.map(|rating| rating as u8))
                },
            )
            .optional()?
            .flatten();

        let quality = score_quality(QualityInput {
            completion,
            pace_cv,
            has_interval_plan: planned.as_ref().is_some_and(|planned| planned.has_interval),
            planned_hr_low: planned
                .as_ref()
                .and_then(|planned| planned.hr_low)
                .map(f64::from),
            planned_hr_high: planned
                .as_ref()
                .and_then(|planned| planned.hr_high)
                .map(f64::from),
            avg_hr: workout.avg_hr,
            load_ratio,
            recovery_score: recovery_score.map(|score| score as f64),
            feedback_rating,
        });
        Ok(Some(WorkoutQuality {
            workout_id: workout_id.into(),
            date: date.to_string(),
            planned_name: planned.map(|planned| planned.name),
            completion,
            completion_basis,
            pace_cv,
            load_ratio,
            recovery_score,
            feedback_rating,
            pace_cv_basis,
            main_set_splits,
            split_segments,
            quality,
        }))
    }

    fn quality_load_ratio(
        &self,
        date: NaiveDate,
        training_load: Option<f64>,
        trimp: Option<f64>,
    ) -> Result<Option<f64>> {
        let use_training_load = training_load.is_some();
        let current = if use_training_load {
            training_load
        } else {
            trimp
        };
        let current = current.filter(|value| value.is_finite() && *value > 0.0);
        let Some(current) = current else {
            return Ok(None);
        };
        let start = date - Duration::days(28);
        let sql = if use_training_load {
            "SELECT AVG(training_load) FROM workouts_visible
             WHERE date(start_time,'localtime') >= ?1 AND date(start_time,'localtime') < ?2
               AND training_load IS NOT NULL AND training_load > 0"
        } else {
            "SELECT AVG(a.trimp) FROM workout_analytics a
             JOIN workouts_visible w ON w.workout_id=a.workout_id
             WHERE date(w.start_time,'localtime') >= ?1 AND date(w.start_time,'localtime') < ?2
               AND a.trimp IS NOT NULL AND a.trimp > 0"
        };
        let baseline: Option<f64> = self
            .conn
            .query_row(sql, [start.to_string(), date.to_string()], |row| {
                row.get::<_, Option<f64>>(0)
            })
            .optional()?
            .flatten();
        Ok(baseline
            .filter(|value| value.is_finite() && *value > 0.0)
            .map(|baseline| current / baseline))
    }

    pub fn plan_review(&self, from: NaiveDate, to: NaiveDate) -> Result<PlanReview> {
        if to < from || (to - from).num_days() > 366 {
            return Ok(PlanReview {
                from: from.to_string(),
                to: to.to_string(),
                planned_days: 0,
                completed_days: 0,
                missed_days: 0,
                partial_days: 0,
                unverified_days: 0,
                extra_days: 0,
                completion_rate: None,
                volume_completion: None,
                average_quality: None,
                score: None,
                grade: "unknown",
                confidence: "low",
                insights: vec!["insufficient_data"],
                suggestions: vec!["more_data"],
                days: Vec::new(),
            });
        }
        let adherence = self.plan_adherence(from, to)?;
        let mut planned_days = 0i64;
        let mut completed_days = 0i64;
        let mut missed_days = 0i64;
        let mut partial_days = 0i64;
        let mut unverified_days = 0i64;
        let mut extra_days = 0i64;
        let mut completion_sum = 0.0;
        let mut volume_score_sum = 0.0;
        let mut volume_count = 0i64;
        let mut quality_sum = 0.0;
        let mut quality_count = 0i64;
        let mut days = Vec::new();

        for day in adherence {
            let planned = day.planned;
            let compatible: Vec<&super::plan_adherence::ActualDay> = day
                .actual
                .iter()
                .filter(|actual| planned.as_ref().is_none_or(|_plan| actual.compatible))
                .collect();
            let actual_meters = if compatible.is_empty() {
                Some(0.0)
            } else {
                let known: Vec<f64> = compatible
                    .iter()
                    .filter_map(|actual| actual.meters)
                    .filter(|meters| meters.is_finite() && *meters >= 0.0)
                    .collect();
                (!known.is_empty()).then(|| known.iter().sum::<f64>())
            };
            let actual_seconds = if compatible.is_empty() {
                Some(0)
            } else {
                compatible
                    .iter()
                    .filter_map(|actual| actual.seconds)
                    .reduce(|a, b| a + b)
            };
            let (completion, _) = planned.as_ref().map_or((None, None), |plan| {
                completion_ratio(plan.seconds, plan.meters, actual_seconds, actual_meters)
            });
            if let Some(ratio) = completion {
                // 每节课先转换为无量纲比例。课量偏差按节计分，避免少练和超量互相抵消。
                completion_sum += ratio;
                volume_score_sum += (1.0 - (ratio - 1.0).abs()).clamp(0.0, 1.0) * 100.0;
                volume_count += 1;
            }

            let mut day_quality = Vec::new();
            for actual in &compatible {
                if let Some(quality) = self.workout_quality(&actual.workout_id)? {
                    if let Some(score) = quality.quality.score {
                        day_quality.push(f64::from(score));
                    }
                }
            }
            let quality_score = (!day_quality.is_empty())
                .then(|| day_quality.iter().sum::<f64>() / day_quality.len() as f64);
            if let Some(score) = quality_score.filter(|_| planned.is_some()) {
                quality_sum += score;
                quality_count += 1;
            }

            let verdict = if let Some(plan) = &planned {
                planned_days += 1;
                if compatible.is_empty() {
                    missed_days += 1;
                    "missed"
                } else {
                    match completion {
                        Some(ratio) if ratio < MIN_PLAN_COMPLETION => {
                            partial_days += 1;
                            "partial"
                        }
                        None if plan.warmup_seconds + plan.main_seconds + plan.cooldown_seconds
                            > 0
                            || plan.warmup_meters + plan.main_meters + plan.cooldown_meters > 0 =>
                        {
                            unverified_days += 1;
                            "unverified"
                        }
                        _ => {
                            completed_days += 1;
                            "done"
                        }
                    }
                }
            } else {
                if day.verdict == "extra" {
                    extra_days += 1;
                }
                day.verdict
            };
            let actual_workout_ids = compatible
                .iter()
                .map(|actual| actual.workout_id.clone())
                .collect();
            days.push(PlanReviewDay {
                date: day.date,
                verdict,
                planned_name: planned.map(|plan| plan.name),
                actual_workout_ids,
                completion,
                quality_score: quality_score.map(|score| score.round() as u8),
            });
        }

        let evaluated_days = planned_days - unverified_days;
        let completion_rate =
            (evaluated_days > 0).then(|| completed_days as f64 / evaluated_days as f64 * 100.0);
        let volume_completion =
            (volume_count > 0).then(|| completion_sum / volume_count as f64 * 100.0);
        let average_quality = (quality_count > 0).then(|| quality_sum / quality_count as f64);
        let volume_score = (volume_count > 0).then(|| volume_score_sum / volume_count as f64);
        let score = completion_rate.map(|adherence_score| {
            let value = match (volume_score, average_quality) {
                (Some(volume), Some(quality)) => {
                    adherence_score * 0.6 + volume * 0.2 + quality * 0.2
                }
                (Some(volume), None) => adherence_score * 0.7 + volume * 0.3,
                (None, Some(quality)) => adherence_score * 0.7 + quality * 0.3,
                (None, None) => adherence_score,
            };
            value.round().clamp(0.0, 100.0) as u8
        });
        let grade = match score {
            Some(value) if value >= 85 => "excellent",
            Some(value) if value >= 70 => "good",
            Some(value) if value >= 55 => "fair",
            Some(_) => "poor",
            None => "unknown",
        };
        let confidence = if evaluated_days >= 4 && quality_count >= 2 {
            "high"
        } else if evaluated_days >= 2 {
            "medium"
        } else {
            "low"
        };
        let mut insights = Vec::new();
        if evaluated_days == 0 {
            insights.push("insufficient_data");
        } else if completion_rate.is_some_and(|rate| rate >= 90.0) {
            insights.push("adherence_strong");
        } else if completion_rate.is_some_and(|rate| rate >= 60.0) {
            insights.push("adherence_ok");
        } else {
            insights.push("adherence_low");
        }
        if extra_days > 0 {
            insights.push("extra_sessions");
        }
        if average_quality.is_some_and(|quality| quality < 70.0) {
            insights.push("quality_low");
        }
        if volume_completion.is_some_and(|volume| volume < 80.0) {
            insights.push("volume_low");
        }
        if score.is_some_and(|score| score >= 85) {
            insights.push("plan_effective");
        }

        let mut suggestions = Vec::new();
        if missed_days + partial_days > 0 {
            suggestions.push("keep_regular_schedule");
        }
        if extra_days > 0 && extra_days * 3 > planned_days {
            suggestions.push("review_extra_load");
        }
        if average_quality.is_some_and(|quality| quality < 70.0) {
            suggestions.push("reduce_intensity_or_recover");
        }
        if volume_completion.is_some_and(|volume| volume < 80.0) {
            suggestions.push("adjust_plan_to_time");
        }
        if suggestions.is_empty() {
            suggestions.push(if score.is_some() {
                "progress_gradually"
            } else {
                "more_data"
            });
        }
        insights.sort_unstable();
        insights.dedup();
        suggestions.sort_unstable();
        suggestions.dedup();
        Ok(PlanReview {
            from: from.to_string(),
            to: to.to_string(),
            planned_days,
            completed_days,
            missed_days,
            partial_days,
            unverified_days,
            extra_days,
            completion_rate,
            volume_completion,
            average_quality,
            score,
            grade,
            confidence,
            insights,
            suggestions,
            days,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::training_plan::Sport;

    fn plan(has_interval: bool) -> super::super::plan_adherence::PlannedDay {
        super::super::plan_adherence::PlannedDay {
            plan_workout_id: 1,
            name: "Tempo".into(),
            sport: Sport::Running,
            seconds: Some(2_100),
            meters: None,
            hr_low: None,
            hr_high: None,
            has_interval,
            warmup_seconds: 600,
            main_seconds: 900,
            cooldown_seconds: 600,
            warmup_meters: 0,
            main_meters: 0,
            cooldown_meters: 0,
        }
    }

    fn splits() -> Vec<QualitySplit> {
        [360.0, 330.0, 300.0, 300.0, 300.0, 330.0, 360.0]
            .into_iter()
            .enumerate()
            .map(|(index, pace)| QualitySplit {
                index: index as i32 + 1,
                distance_m: 1_000.0,
                duration_seconds: 300,
                partial: false,
                pace_sec_per_km: Some(pace),
            })
            .collect()
    }

    #[test]
    fn main_set_excludes_warmup_and_cooldown_from_pace_cv() {
        let (cv, basis, count, segments) = evaluate_splits(&splits(), Some(&plan(false)));
        assert_eq!(cv, Some(0.0));
        assert_eq!(basis, "main_set");
        assert_eq!(count, 3);
        assert_eq!(
            segments
                .iter()
                .map(|segment| segment.segment)
                .collect::<Vec<_>>(),
            vec!["warmup", "warmup", "main", "main", "main", "cooldown", "cooldown"]
        );
    }

    #[test]
    fn interval_plan_does_not_turn_expected_pace_changes_into_a_penalty() {
        let (cv, basis, count, segments) = evaluate_splits(&splits(), Some(&plan(true)));
        assert_eq!(cv, None);
        assert_eq!(basis, "interval_plan");
        assert_eq!(count, 3);
        assert_eq!(segments.len(), 7);
    }

    #[test]
    fn unmapped_plan_leaves_pacing_unscored() {
        let mut planned = plan(false);
        planned.seconds = None;
        planned.meters = None;
        let (cv, basis, count, segments) = evaluate_splits(&splits(), Some(&planned));
        assert_eq!(cv, None);
        assert_eq!(basis, "unavailable");
        assert_eq!(count, 0);
        assert!(segments
            .iter()
            .all(|segment| segment.segment == "unlabeled"));
    }

    #[test]
    fn distance_plan_maps_the_same_main_set() {
        let mut planned = plan(false);
        planned.seconds = None;
        planned.meters = Some(7_000);
        planned.warmup_meters = 2_000;
        planned.main_meters = 3_000;
        planned.cooldown_meters = 2_000;
        let (cv, basis, count, segments) = evaluate_splits(&splits(), Some(&planned));
        assert_eq!(cv, Some(0.0));
        assert_eq!(basis, "main_set");
        assert_eq!(count, 3);
        assert_eq!(segments[0].segment, "warmup");
        assert_eq!(segments[6].segment, "cooldown");
    }

    #[test]
    fn too_few_main_set_splits_leaves_pacing_unscored() {
        let mut planned = plan(false);
        planned.warmup_seconds = 900;
        planned.main_seconds = 300;
        planned.cooldown_seconds = 900;
        let (cv, basis, count, _) = evaluate_splits(&splits(), Some(&planned));
        assert_eq!(cv, None);
        assert_eq!(basis, "unavailable");
        assert_eq!(count, 1);
    }

    #[test]
    fn no_plan_high_variability_is_not_penalized() {
        let mut variable = splits();
        for (index, split) in variable.iter_mut().enumerate() {
            split.pace_sec_per_km = Some(if index % 2 == 0 { 240.0 } else { 360.0 });
        }
        let (cv, basis, count, segments) = evaluate_splits(&variable, None);
        assert_eq!(cv, None);
        assert_eq!(basis, "variable_session");
        assert_eq!(count, 0);
        assert!(segments
            .iter()
            .all(|segment| segment.segment == "unlabeled"));
    }

    #[test]
    fn no_plan_steady_run_uses_the_whole_run() {
        let mut steady = splits();
        for split in &mut steady {
            split.pace_sec_per_km = Some(300.0);
        }
        let (cv, basis, count, segments) = evaluate_splits(&steady, None);
        assert_eq!(cv, Some(0.0));
        assert_eq!(basis, "whole_run");
        assert_eq!(count, 0);
        assert!(segments
            .iter()
            .all(|segment| segment.segment == "unlabeled"));
    }
}
