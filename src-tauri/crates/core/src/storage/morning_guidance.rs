//! Morning guidance combines current observations with date-bounded personal history.

use super::analytics::ANALYTICS_REVISION;
use super::*;
use chrono::Days;

const BASELINE_DAYS: u64 = 28;
const BASELINE_MIN_SAMPLES: usize = 14;
const TREND_DAYS: u64 = 7;
const TREND_MIN_SAMPLES: usize = 4;
const LOAD_MAX_AGE_DAYS: i64 = 2;
const LOAD_HIGH_RELATIVE_DIFFERENCE: f64 = 0.15;
const MAD_TO_SIGMA: f64 = 1.4826;
const DEVIATION_SIGMA_MULTIPLIER: f64 = 1.5;

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningGuidance {
    pub date: NaiveDate,
    pub latest_sleep_date: Option<NaiveDate>,
    pub sleep_minutes: MorningSignal,
    pub awake_minutes: MorningSignal,
    pub short_sleep: bool,
    pub hrv_ms: MorningSignal,
    pub resting_hr: MorningSignal,
    /// Source stays fixed across the baseline and the current reading.
    pub resting_hr_source: &'static str,
    pub load: Option<MorningLoad>,
    pub running_power: Option<MorningPower>,
    pub completed_workouts: i64,
    pub action: &'static str,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningSignal {
    pub value: Option<f64>,
    pub baseline: Option<f64>,
    pub baseline_nights: usize,
    pub last_week_median: Option<f64>,
    pub outside_usual_today: Option<bool>,
    pub outside_usual_last_week: Option<bool>,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningLoad {
    pub date: NaiveDate,
    pub long_term: f64,
    pub short_term: f64,
    pub long_term_change_7d: Option<f64>,
    pub above_usual: bool,
    pub fresh: bool,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningPower {
    pub date: NaiveDate,
    pub value: f64,
    pub change_7d: Option<f64>,
    pub latest_effort_date: Option<NaiveDate>,
    pub trend_softens: bool,
}

#[derive(Clone, Copy)]
struct Night {
    minutes: f64,
    awake: Option<f64>,
}

impl Database {
    pub fn morning_guidance(&self, today: NaiveDate) -> Result<MorningGuidance> {
        let from = today - Days::new(BASELINE_DAYS);
        let yesterday = today - Days::new(1);
        let nights = self.morning_nights(from, today)?;
        let sleep_minutes = compare_with_history(
            &nights
                .iter()
                .map(|(date, night)| (*date, night.minutes))
                .collect(),
            today,
            60.0,
            false,
        );
        let awake_minutes = compare_with_history(
            &nights
                .iter()
                .filter_map(|(date, night)| Some((*date, night.awake?)))
                .collect(),
            today,
            20.0,
            true,
        );
        let latest_sleep_date = nights.last_key_value().map(|(date, _)| *date);
        let hrv = self.morning_metric("sleep_hrv", from, today, 1.0..=254.0)?;
        let hrv_floor =
            median(hrv.range(..today).map(|(_, value)| *value).collect()).unwrap_or(0.0) * 0.12;
        let hrv_ms = compare_with_history(&hrv, today, hrv_floor.max(4.0), false);
        let sleep_rhr = self.morning_metric("sleep_rhr", from, today, 25.0..=120.0)?;
        let (rhr, resting_hr_source) = if sleep_rhr.contains_key(&today) {
            (sleep_rhr, "sleep_rhr")
        } else {
            (
                self.morning_metric("resting_hr", from, today, 25.0..=120.0)?,
                "resting_hr",
            )
        };
        let resting_hr = compare_with_history(&rhr, today, 4.0, true);
        let load = self.morning_load(yesterday, today)?;
        let running_power = self.morning_power(yesterday)?;
        let (date, next) = (today.to_string(), (today + Days::new(1)).to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&date, &next);
        let completed_workouts: i64 = self.conn.query_row(
            "SELECT COUNT(*) FROM workouts_visible
             WHERE start_time>=?2 AND start_time<?3 AND date(start_time,'localtime')=?1",
            params![date, lower, upper],
            |row| row.get(0),
        )?;

        let sleep_available = sleep_minutes.outside_usual_today.is_some();
        let hrv_available = hrv_ms.outside_usual_today.is_some();
        let rhr_available = resting_hr.outside_usual_today.is_some();
        let observed_load = load.as_ref().filter(|load| load.fresh);
        let above_usual = observed_load.is_some_and(|load| load.above_usual);
        let short_sleep = sleep_minutes.value.is_some_and(|minutes| minutes < 360.0);
        let deviations = [
            short_sleep
                || sleep_minutes.outside_usual_today == Some(true)
                || awake_minutes.outside_usual_today == Some(true)
                || sleep_minutes.outside_usual_last_week == Some(true),
            hrv_ms.outside_usual_today == Some(true)
                || hrv_ms.outside_usual_last_week == Some(true),
            resting_hr.outside_usual_today == Some(true)
                || resting_hr.outside_usual_last_week == Some(true),
        ]
        .into_iter()
        .filter(|value| *value)
        .count();
        let action = if completed_workouts > 0 {
            "review_completed"
        } else if !sleep_available || !(hrv_available || rhr_available) {
            "insufficient"
        } else if deviations >= 2 || (deviations >= 1 && above_usual) {
            "ease_off"
        } else if deviations > 0
            || above_usual
            || !hrv_available
            || !rhr_available
            || observed_load.is_none()
            || running_power
                .as_ref()
                .is_some_and(|power| power.trend_softens)
        {
            "check_warmup"
        } else {
            "follow_plan"
        };
        Ok(MorningGuidance {
            date: today,
            latest_sleep_date,
            sleep_minutes,
            awake_minutes,
            short_sleep,
            hrv_ms,
            resting_hr,
            resting_hr_source,
            load,
            running_power,
            completed_workouts,
            action,
        })
    }

    fn morning_nights(&self, from: NaiveDate, to: NaiveDate) -> Result<BTreeMap<NaiveDate, Night>> {
        let (start, end) = (from.to_string(), to.to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&start, &end);
        let mut stmt = self.conn.prepare(
            "SELECT date(end_time,'localtime'),duration_minutes,
                    CASE WHEN awake_available=1 AND awake_minutes>=0 THEN awake_minutes END
             FROM sleep_sessions_shown
             WHERE end_time>=?3 AND end_time<?4 AND date(end_time,'localtime') BETWEEN ?1 AND ?2
               AND duration_minutes>=60
               AND (date(start_time,'localtime') < date(end_time,'localtime')
                    OR CAST(strftime('%H',end_time,'localtime') AS INTEGER)<13)
             ORDER BY date(end_time,'localtime'),duration_minutes DESC,end_time DESC,id DESC",
        )?;
        let mut nights = BTreeMap::new();
        for row in stmt.query_map(params![start, end, lower, upper], |r| {
            Ok((
                r.get::<_, String>(0)?,
                Night {
                    minutes: r.get(1)?,
                    awake: r.get(2)?,
                },
            ))
        })? {
            let (day, night) = row?;
            if let Ok(date) = NaiveDate::parse_from_str(&day, "%Y-%m-%d") {
                nights.entry(date).or_insert(night);
            }
        }
        Ok(nights)
    }

    fn morning_metric(
        &self,
        metric: &str,
        from: NaiveDate,
        to: NaiveDate,
        valid: std::ops::RangeInclusive<f64>,
    ) -> Result<BTreeMap<NaiveDate, f64>> {
        Ok(self
            .daily_metric_points(metric, None, &from.to_string(), &to.to_string())?
            .into_iter()
            .filter(|point| valid.contains(&point.value))
            .filter_map(|point| {
                Some((
                    NaiveDate::parse_from_str(&point.date, "%Y-%m-%d").ok()?,
                    point.value,
                ))
            })
            .collect())
    }

    fn morning_load(&self, yesterday: NaiveDate, today: NaiveDate) -> Result<Option<MorningLoad>> {
        let row: Option<(String, f64, f64)> = self
            .conn
            .query_row(
                "SELECT date,fitness,fatigue FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND analysis_rev=?3 AND form IS NOT NULL
             ORDER BY date DESC LIMIT 1",
                params![
                    (yesterday - Days::new(BASELINE_DAYS)).to_string(),
                    yesterday.to_string(),
                    ANALYTICS_REVISION
                ],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
            )
            .optional()?;
        let Some((date, long_term, short_term)) = row else {
            return Ok(None);
        };
        let date = NaiveDate::parse_from_str(&date, "%Y-%m-%d")
            .map_err(|error| ZeppBridgeError::ParseError(error.to_string()))?;
        let previous: Option<f64> = self.conn.query_row(
            "SELECT fitness FROM daily_performance WHERE date=?1 AND analysis_rev=?2 AND form IS NOT NULL",
            params![(date - Days::new(TREND_DAYS)).to_string(), ANALYTICS_REVISION], |r| r.get(0)
        ).optional()?;
        Ok(Some(MorningLoad {
            date,
            long_term,
            short_term,
            long_term_change_7d: previous.map(|value| long_term - value),
            above_usual: long_term + short_term >= 1.0
                && (short_term - long_term) / ((short_term + long_term) * 0.5)
                    > LOAD_HIGH_RELATIVE_DIFFERENCE,
            fresh: (today - date).num_days() <= LOAD_MAX_AGE_DAYS,
        }))
    }

    fn morning_power(&self, end: NaiveDate) -> Result<Option<MorningPower>> {
        let row: Option<(String, f64)> = self
            .conn
            .query_row(
                "SELECT date,current_power FROM daily_performance
             WHERE date BETWEEN ?1 AND ?2 AND current_power IS NOT NULL AND analysis_rev=?3
             ORDER BY date DESC LIMIT 1",
                params![
                    (end - Days::new(TREND_DAYS)).to_string(),
                    end.to_string(),
                    ANALYTICS_REVISION
                ],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .optional()?;
        let Some((date, value)) = row else {
            return Ok(None);
        };
        let date = NaiveDate::parse_from_str(&date, "%Y-%m-%d")
            .map_err(|error| ZeppBridgeError::ParseError(error.to_string()))?;
        let previous: Option<f64> = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
             WHERE date=?1 AND current_power IS NOT NULL AND analysis_rev=?2",
                params![
                    (date - Days::new(TREND_DAYS)).to_string(),
                    ANALYTICS_REVISION
                ],
                |r| r.get(0),
            )
            .optional()?;
        let (from, to) = (
            (end - Days::new(crate::analytics::CURRENT_POWER_WINDOW_DAYS as u64)).to_string(),
            end.to_string(),
        );
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
        let latest_effort: Option<String> = self.conn.query_row(
            "SELECT date(w.start_time,'localtime') FROM workouts_visible w
             JOIN workout_analytics a ON a.workout_id=w.workout_id
             WHERE w.start_time>=?3 AND w.start_time<?4 AND date(w.start_time,'localtime') BETWEEN ?1 AND ?2
               AND a.instant_power IS NOT NULL AND a.analysis_rev=?5
             ORDER BY w.start_time DESC LIMIT 1",
            params![from,to,lower,upper,ANALYTICS_REVISION], |r| r.get(0)
        ).optional()?;
        let latest_effort_date =
            latest_effort.and_then(|date| NaiveDate::parse_from_str(&date, "%Y-%m-%d").ok());
        let change_7d = previous.map(|old| value - old);
        let trend_softens = latest_effort_date
            .is_some_and(|effort| (end - effort).num_days() < TREND_DAYS as i64)
            && change_7d.is_some_and(|change| change <= -(value * 0.05).max(2.0));
        Ok(Some(MorningPower {
            date,
            value,
            change_7d,
            latest_effort_date,
            trend_softens,
        }))
    }
}

fn compare_with_history(
    values: &BTreeMap<NaiveDate, f64>,
    today: NaiveDate,
    minimum_shift: f64,
    higher_is_adverse: bool,
) -> MorningSignal {
    let historical: Vec<_> = values
        .range((today - Days::new(BASELINE_DAYS))..today)
        .map(|(_, value)| *value)
        .collect();
    let baseline_nights = historical.len();
    let baseline = (baseline_nights >= BASELINE_MIN_SAMPLES)
        .then(|| median(historical.clone()))
        .flatten();
    let limit = baseline
        .and_then(|center| {
            median(
                historical
                    .iter()
                    .map(|value| (value - center).abs())
                    .collect(),
            )
        })
        .map_or(minimum_shift, |mad| {
            (DEVIATION_SIGMA_MULTIPLIER * MAD_TO_SIGMA * mad).max(minimum_shift)
        });
    let last_week: Vec<_> = values
        .range((today - Days::new(TREND_DAYS))..today)
        .map(|(_, value)| *value)
        .collect();
    let last_week_median = (last_week.len() >= TREND_MIN_SAMPLES)
        .then(|| median(last_week))
        .flatten();
    let value = values.get(&today).copied();
    let deviates = |value: Option<f64>| {
        value.zip(baseline).map(|(measured, usual)| {
            if higher_is_adverse {
                measured - usual >= limit
            } else {
                usual - measured >= limit
            }
        })
    };
    MorningSignal {
        value,
        baseline,
        baseline_nights,
        last_week_median,
        outside_usual_today: deviates(value),
        outside_usual_last_week: deviates(last_week_median),
    }
}

fn median(mut values: Vec<f64>) -> Option<f64> {
    if values.is_empty() {
        return None;
    }
    values.sort_by(f64::total_cmp);
    Some((values[(values.len() - 1) / 2] + values[values.len() / 2]) / 2.0)
}
