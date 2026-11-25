//! 成绩跑力：从最近训练的分段里找最快 5K/10K，换算成 Daniels VDOT，并预测
//! 其他比赛距离的成绩。
//!
//! 和 `analytics::instant_power` 的心率估算并列：成绩跑力只认真实跑出来的
//! 分段，不依赖心率带和稳定段；没有 5K/10K 时宁可不给，也不拿长距离慢跑
//! 的平均配速冒充。

use super::*;

use crate::analytics::{
    best_window, race_predictions, training_paces, vdot, RacePrediction, SplitEffort,
    TrainingPaceZone, PERFORMANCE_DISTANCE_10K_M, PERFORMANCE_DISTANCE_5K_M,
    PERFORMANCE_WINDOW_DAYS,
};

use crate::storage::analytics::TrendPoint;

use chrono::{Duration, Local, NaiveDate};

use serde::Serialize;

/// 只有路跑和跑步机参与成绩跑力。越野有爬升，同一条 5K 会慢很多，
/// 混进来会让预测失真。
const RACE_TYPES_SQL: &str = "'run', 'treadmill'";

/// 参与当前成绩跑力的距离。
const PERFORMANCE_TARGETS: [f64; 2] = [PERFORMANCE_DISTANCE_5K_M, PERFORMANCE_DISTANCE_10K_M];

/// 一次可用的 5K/10K 成绩。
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
}

/// 成绩跑力、对应的最佳成绩和比赛预测。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PerformanceSummary {
    pub window_days: i64,
    pub power: Option<f64>,
    /// 上一个同长度窗口的成绩跑力，用于对比。
    pub previous_power: Option<f64>,
    pub best_5k: Option<PerformanceEffort>,
    pub best_10k: Option<PerformanceEffort>,
    pub predictions: Vec<RacePrediction>,
}

/// 当前跑力对应的训练配速区间。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TrainingZones {
    pub power: Option<f64>,
    /// `current`（42 天当前跑力）或 `race`（竞赛跑力兜底）。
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

#[derive(Debug, Default)]
struct BestPerformance {
    best_5k: Option<PerformanceEffort>,
    best_10k: Option<PerformanceEffort>,
    power: Option<f64>,
}

impl Database {
    /// 最近 180 天的成绩跑力与比赛预测。
    pub fn performance_summary(&self) -> Result<PerformanceSummary> {
        let today = Local::now().date_naive();
        let current_start = today - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let previous_end = current_start - Duration::days(1);
        let previous_start = previous_end - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let current = self.best_performance(current_start, today)?;
        let previous = self.best_performance(previous_start, previous_end)?;
        let predictions = current.power.map(race_predictions).unwrap_or_default();
        Ok(PerformanceSummary {
            window_days: PERFORMANCE_WINDOW_DAYS,
            power: current.power,
            previous_power: previous.power,
            best_5k: current.best_5k,
            best_10k: current.best_10k,
            predictions,
        })
    }

    /// 逐日的成绩跑力：每天取「当天往前 180 天」里的最佳成绩。
    ///
    /// 没有 5K/10K 的日期不出点，图上就是空的；一旦跑出新的最好成绩，
    /// 曲线会在那天抬升。
    pub fn performance_power_trend(&self, window_days: i64) -> Result<Vec<TrendPoint>> {
        let days = window_days.clamp(1, 3650);
        let today = Local::now().date_naive();
        let start = today - Duration::days(days - 1);
        let load_start = start - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
        let efforts = self.performance_efforts(load_start, today, &PERFORMANCE_TARGETS)?;
        let dated: Vec<(NaiveDate, f64)> = efforts
            .iter()
            .filter_map(|effort| {
                NaiveDate::parse_from_str(&effort.date, "%Y-%m-%d")
                    .ok()
                    .map(|date| (date, effort.power))
            })
            .collect();
        let mut points = Vec::new();
        let mut day = start;
        while day <= today {
            let window_start = day - Duration::days(PERFORMANCE_WINDOW_DAYS - 1);
            let mut power: Option<f64> = None;
            for (date, value) in &dated {
                if *date < window_start || *date > day {
                    continue;
                }
                power = Some(match power {
                    Some(current) => current.max(*value),
                    None => *value,
                });
            }
            if let Some(value) = power {
                points.push(TrendPoint {
                    date: day.to_string(),
                    value: round1(value),
                });
            }
            day += Duration::days(1);
        }
        Ok(points)
    }

    fn best_performance(&self, start: NaiveDate, end: NaiveDate) -> Result<BestPerformance> {
        let efforts = self.performance_efforts(start, end, &PERFORMANCE_TARGETS)?;
        let mut best_5k: Option<PerformanceEffort> = None;
        let mut best_10k: Option<PerformanceEffort> = None;
        for effort in &efforts {
            if effort.distance_m == PERFORMANCE_DISTANCE_5K_M {
                if best_5k
                    .as_ref()
                    .is_none_or(|current| effort.duration_seconds < current.duration_seconds)
                {
                    best_5k = Some(effort.clone());
                }
            } else if effort.distance_m == PERFORMANCE_DISTANCE_10K_M
                && best_10k
                    .as_ref()
                    .is_none_or(|current| effort.duration_seconds < current.duration_seconds)
            {
                best_10k = Some(effort.clone());
            }
        }
        // 两个距离各有一个 VDOT；取更高的那个代表「最近跑出过的最好水平」。
        // 如果打平，用更新的成绩，避免半年前的旧 PB 压过现在。
        let mut power: Option<f64> = None;
        let mut chosen_date: Option<NaiveDate> = None;
        for effort in [best_5k.as_ref(), best_10k.as_ref()].into_iter().flatten() {
            let date = NaiveDate::parse_from_str(&effort.date, "%Y-%m-%d").ok();
            let is_better = match power {
                None => true,
                Some(current) => {
                    effort.power > current || (effort.power == current && date > chosen_date)
                }
            };
            if is_better {
                power = Some(effort.power);
                chosen_date = date;
            }
        }
        Ok(BestPerformance {
            best_5k,
            best_10k,
            power,
        })
    }

    /// 窗口内所有可用的目标距离成绩。
    fn performance_efforts(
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
                    if let Some(effort) = make_effort(&workout, target, seconds) {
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
                if let Some(effort) = make_effort(&workout, target, seconds * target / distance) {
                    efforts.push(effort);
                }
            }
        }
        Ok(efforts)
    }

    /// 当前跑力换算的训练配速区间；没有当前跑力时用竞赛跑力兜底。
    pub fn training_zones(&self) -> Result<TrainingZones> {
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
        if let Some(power) = current {
            return Ok(TrainingZones {
                power: Some(power),
                source: "current".into(),
                zones: training_paces(power),
            });
        }
        let race = self.performance_summary()?.power;
        Ok(TrainingZones {
            power: race,
            source: "race".into(),
            zones: race.map(training_paces).unwrap_or_default(),
        })
    }

    fn performance_workouts(&self, start: &str, end: &str) -> Result<Vec<WorkoutEffortSource>> {
        let mut statement = self.conn.prepare(&format!(
            "SELECT workout_id, date(start_time, 'localtime'), distance_meters,
                    COALESCE(NULLIF(moving_seconds, 0),
                        CAST(ROUND((julianday(end_time) - julianday(start_time)) * 86400) AS INTEGER))
             FROM workouts_visible
             WHERE COALESCE(workout_type_override, workout_type) IN ({RACE_TYPES_SQL})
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

fn make_effort(
    workout: &WorkoutEffortSource,
    distance_m: f64,
    seconds: f64,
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
    })
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
