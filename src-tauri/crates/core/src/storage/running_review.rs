//! Descriptive running metrics from complete kilometre splits. Pace zones use the
//! training reference available at the end of the requested period.

use super::*;
use crate::analytics::{pace_zone_index, trimp, AthleteThresholds};

const TAPER_BASELINE_WEEKS: usize = 4;
const MIN_BASELINE_WEEKS: usize = 3;
// Eligibility filters for comparing like-for-like efforts, not physiological cutoffs.
const DURABILITY_MIN_SECONDS: f64 = 2700.0;
const DURABILITY_MAX_PACE_CV: f64 = 0.08;
const DURABILITY_MAX_ELEVATION_CHANGE_M: f64 = 20.0;

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RunningReview {
    pub from: String,
    pub to: String,
    pub road_runs: usize,
    pub treadmill_runs: usize,
    pub road_moving_seconds: i64,
    pub pace_reference: Option<String>,
    pub pace_zones: Vec<PaceExposure>,
    pub threshold_hr_date: Option<String>,
    pub threshold_hr: Option<f64>,
    pub heart_rate_seconds: Option<[i64; 3]>,
    pub road_stability: Vec<SplitStability>,
    pub treadmill_stability: Vec<SplitStability>,
    pub durability_samples: usize,
    pub median_decoupling_pct: Option<f64>,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PaceExposure {
    pub key: &'static str,
    pub seconds: i64,
    pub measured_trimp: Option<f64>,
    pub heart_rate_seconds: i64,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SplitStability {
    pub week_start: String,
    pub workouts: usize,
    pub median_cv_pct: f64,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TaperReference {
    pub baseline_weeks_with_running: usize,
    pub baseline_weekly_meters: Option<f64>,
    pub recent_seven_day_meters: f64,
}

#[derive(Debug)]
struct CompleteSplit {
    index: i64,
    seconds: i64,
    meters: f64,
    hr: Option<f64>,
    elevation_change: Option<f64>,
}

impl CompleteSplit {
    fn pace(&self) -> f64 {
        self.seconds as f64 * 1000.0 / self.meters
    }
}

impl Database {
    pub fn running_review(&self, from: NaiveDate, to: NaiveDate) -> Result<RunningReview> {
        let days = (to - from).num_days() + 1;
        if !(1..=366).contains(&days) {
            return Err(ZeppBridgeError::ConfigError(
                "跑步分析须使用 1 至 366 天的日期范围".into(),
            ));
        }
        let from_text = from.to_string();
        let to_text = to.to_string();
        let (lower, upper) = super::utc_bounds_or_unbounded(&from_text, &to_text);
        let zones = self.training_zones_ending(to)?;
        let threshold = self.review_threshold_hr(to)?;
        let anchors = self.review_heart_rate_anchors(to)?;
        let mut report = RunningReview {
            from: from_text.clone(),
            to: to_text.clone(),
            road_runs: 0,
            treadmill_runs: 0,
            road_moving_seconds: 0,
            pace_reference: (!zones.zones.is_empty()).then_some(zones.source),
            pace_zones: zones
                .zones
                .iter()
                .map(|zone| PaceExposure {
                    key: zone.key,
                    seconds: 0,
                    measured_trimp: None,
                    heart_rate_seconds: 0,
                })
                .collect(),
            threshold_hr_date: threshold.as_ref().map(|(date, _)| date.clone()),
            threshold_hr: threshold.map(|(_, value)| value),
            heart_rate_seconds: None,
            road_stability: Vec::new(),
            treadmill_stability: Vec::new(),
            durability_samples: 0,
            median_decoupling_pct: None,
        };
        let mut workouts = self.conn.prepare(
            "SELECT workout_id, date(start_time,'localtime'),
                    COALESCE(workout_type_override,workout_type),
                    COALESCE(NULLIF(moving_seconds,0),
                            CAST(ROUND((julianday(end_time)-julianday(start_time))*86400) AS INTEGER))
             FROM workouts_visible w
             WHERE start_time >= ?3 AND start_time < ?4
               AND date(start_time,'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(workout_type_override,workout_type) IN ('run','treadmill')
               AND NOT EXISTS (SELECT 1 FROM workout_local_state s WHERE s.workout_id=w.workout_id
                               AND s.exclude_from_performance=1)",
        )?;
        let mut splits = self.conn.prepare(
            "SELECT split_index,duration_seconds,distance_m,avg_hr,elevation_gain_m,elevation_loss_m
             FROM workout_splits
             WHERE workout_id=?1 AND partial=0 AND distance_m BETWEEN 999 AND 1001
               AND duration_seconds BETWEEN 125 AND 1000
             ORDER BY split_index",
        )?;
        let mut road = BTreeMap::<NaiveDate, Vec<f64>>::new();
        let mut treadmill = BTreeMap::<NaiveDate, Vec<f64>>::new();
        let mut decoupling = Vec::new();
        let rows = workouts.query_map(params![from_text, to_text, lower, upper], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, String>(1)?,
                row.get::<_, String>(2)?,
                row.get::<_, Option<i64>>(3)?,
            ))
        })?;
        for row in rows {
            let (workout_id, date, kind, moving_seconds) = row?;
            let Ok(date) = NaiveDate::parse_from_str(&date, "%Y-%m-%d") else {
                continue;
            };
            let week = date
                - Duration::days(i64::from(
                    chrono::Datelike::weekday(&date).num_days_from_monday(),
                ));
            let is_road = kind == "run";
            let target = if is_road {
                report.road_runs += 1;
                &mut road
            } else {
                report.treadmill_runs += 1;
                &mut treadmill
            };
            let laps = splits
                .query_map([workout_id], |row| {
                    let gain: Option<f64> = row.get(4)?;
                    let loss: Option<f64> = row.get(5)?;
                    Ok(CompleteSplit {
                        index: row.get(0)?,
                        seconds: row.get(1)?,
                        meters: row.get(2)?,
                        hr: row.get::<_, Option<f64>>(3)?.filter(|hr| valid_hr(*hr)),
                        elevation_change: gain
                            .zip(loss)
                            .map(|(gain, loss)| gain.abs() + loss.abs()),
                    })
                })?
                .collect::<rusqlite::Result<Vec<_>>>()?;
            let pace_cv = contiguous_pace_cv(&laps);
            if let Some(cv) = pace_cv {
                target.entry(week).or_default().push(cv * 100.0);
            }
            if !is_road {
                continue;
            }
            // A few devices include paused seconds in lap times, so compare coverage
            // with the larger of the workout clock and the measured lap time.
            let lap_seconds = laps.iter().map(|lap| lap.seconds).sum::<i64>();
            report.road_moving_seconds += moving_seconds.unwrap_or(0).max(lap_seconds);
            for lap in &laps {
                if let Some(index) = pace_zone_index(&zones.zones, lap.pace()) {
                    let zone = &mut report.pace_zones[index];
                    zone.seconds += lap.seconds;
                    if let Some(load) =
                        anchors.and_then(|anchors| trimp(lap.seconds, lap.hr, &[], anchors))
                    {
                        zone.heart_rate_seconds += lap.seconds;
                        *zone.measured_trimp.get_or_insert(0.0) += load;
                    }
                }
                if let (Some(hr), Some(threshold)) = (lap.hr, report.threshold_hr) {
                    let index = usize::from(hr >= 0.9 * threshold) + usize::from(hr >= threshold);
                    report.heart_rate_seconds.get_or_insert([0; 3])[index] += lap.seconds;
                }
            }
            if let Some(value) = durability_decoupling(&laps, pace_cv) {
                decoupling.push(value);
            }
        }
        for zone in &mut report.pace_zones {
            zone.measured_trimp = zone.measured_trimp.map(round1);
        }
        report.road_stability = stability_weeks(road);
        report.treadmill_stability = stability_weeks(treadmill);
        report.durability_samples = decoupling.len();
        report.median_decoupling_pct = median(decoupling).map(round1);
        Ok(report)
    }

    /// Five completed rolling weeks, with the last week kept separate from the baseline.
    pub fn taper_reference(&self, end: NaiveDate) -> Result<TaperReference> {
        let start = end - Duration::days((TAPER_BASELINE_WEEKS as i64 + 1) * 7 - 1);
        let (from, to) = (start.to_string(), end.to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
        let mut weekly = [0.0_f64; TAPER_BASELINE_WEEKS + 1];
        let mut stmt = self.conn.prepare(
            "SELECT date(start_time,'localtime'),distance_meters FROM workouts_visible
             WHERE start_time >= ?3 AND start_time < ?4
               AND date(start_time,'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(workout_type_override,workout_type) IN ('run','treadmill','trail_running')
               AND distance_meters>0",
        )?;
        for row in stmt.query_map(params![from, to, lower, upper], |row| {
            Ok((row.get::<_, String>(0)?, row.get::<_, f64>(1)?))
        })? {
            let (date, meters) = row?;
            if let Ok(date) = NaiveDate::parse_from_str(&date, "%Y-%m-%d") {
                weekly[((date - start).num_days() / 7) as usize] += meters;
            }
        }
        let baseline = &weekly[..TAPER_BASELINE_WEEKS];
        let weeks = baseline.iter().filter(|distance| **distance > 0.0).count();
        Ok(TaperReference {
            baseline_weeks_with_running: weeks,
            baseline_weekly_meters: (weeks >= MIN_BASELINE_WEEKS)
                .then(|| median(baseline.to_vec()).unwrap()),
            recent_seven_day_meters: weekly[TAPER_BASELINE_WEEKS],
        })
    }

    fn review_threshold_hr(&self, to: NaiveDate) -> Result<Option<(String, f64)>> {
        let from = (to - Duration::days(89)).to_string();
        Ok(self
            .conn
            .query_row(
                "SELECT date,value FROM daily_metrics WHERE metric='lactate_threshold_hr'
               AND date BETWEEN ?1 AND ?2 AND value BETWEEN 30 AND 240
             ORDER BY date DESC,id DESC LIMIT 1",
                params![from, to.to_string()],
                |row| Ok((row.get(0)?, row.get(1)?)),
            )
            .optional()?)
    }

    fn review_heart_rate_anchors(&self, to: NaiveDate) -> Result<Option<AthleteThresholds>> {
        let rest: Option<f64> = self.conn.query_row(
            "SELECT AVG(value) FROM daily_metrics WHERE metric='resting_hr'
               AND date BETWEEN ?1 AND ?2 AND value BETWEEN 30 AND 120",
            params![(to - Duration::days(29)).to_string(), to.to_string()],
            |row| row.get(0),
        )?;
        let from = (to - Duration::days(364)).to_string();
        let end = to.to_string();
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &end);
        let max: Option<f64> = self.conn.query_row(
            "SELECT MAX(max_hr) FROM workouts_visible WHERE start_time >= ?3 AND start_time < ?4
               AND date(start_time,'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(workout_type_override,workout_type) IN ('run','treadmill')
               AND max_hr BETWEEN 100 AND 230",
            params![from, end, lower, upper],
            |row| row.get(0),
        )?;
        Ok(max
            .zip(rest)
            .filter(|(max, rest)| max - rest >= 30.0)
            .map(|(max_hr, resting_hr)| AthleteThresholds { max_hr, resting_hr }))
    }
}

fn valid_hr(value: f64) -> bool {
    (30.0..=240.0).contains(&value)
}

fn contiguous_pace_cv(laps: &[CompleteSplit]) -> Option<f64> {
    if laps.len() < 3
        || laps
            .windows(2)
            .any(|pair| pair[1].index != pair[0].index + 1)
    {
        return None;
    }
    let len = laps.len() as f64;
    let mean = laps.iter().map(CompleteSplit::pace).sum::<f64>() / len;
    let variance = laps
        .iter()
        .map(|lap| (lap.pace() - mean).powi(2))
        .sum::<f64>()
        / len;
    Some(variance.sqrt() / mean)
}

fn durability_decoupling(laps: &[CompleteSplit], cv: Option<f64>) -> Option<f64> {
    if !cv.is_some_and(|cv| cv <= DURABILITY_MAX_PACE_CV) {
        return None;
    }
    let count = (laps.len() - 1) / 2;
    if count < 3 || laps.iter().map(|lap| lap.seconds as f64).sum::<f64>() < DURABILITY_MIN_SECONDS
    {
        return None;
    }
    // Skip the first full kilometre and compare equally sized blocks.
    let workload = |part: &[CompleteSplit]| {
        let mut beats = 0.0;
        let mut meters = 0.0;
        for lap in part {
            if lap.elevation_change? > DURABILITY_MAX_ELEVATION_CHANGE_M {
                return None;
            }
            beats += lap.hr? * lap.seconds as f64;
            meters += lap.meters;
        }
        Some(beats / meters)
    };
    let early = workload(&laps[1..=count])?;
    let late = workload(&laps[laps.len() - count..])?;
    Some((late / early - 1.0) * 100.0)
}

fn stability_weeks(weeks: BTreeMap<NaiveDate, Vec<f64>>) -> Vec<SplitStability> {
    weeks
        .into_iter()
        .map(|(week, values)| SplitStability {
            week_start: week.to_string(),
            workouts: values.len(),
            median_cv_pct: round1(median(values).unwrap()),
        })
        .collect()
}

fn median(mut values: Vec<f64>) -> Option<f64> {
    if values.is_empty() {
        return None;
    }
    values.sort_by(f64::total_cmp);
    let mid = values.len() / 2;
    Some(if values.len().is_multiple_of(2) {
        (values[mid - 1] + values[mid]) / 2.0
    } else {
        values[mid]
    })
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
