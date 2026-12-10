//! 五维能力画像的数据库聚合查询。
//!
//! 整合跑力、乳酸阈值、长跑心脏漂移解耦、分公里配速稳态和步态动力学参数，
//! 在 `analytics::ability` 生成结构化五维分析。

use super::*;
use crate::analytics::{
    evaluate_ability_profile, AbilityInput, RunningAbilityProfile, FITNESS_TAU_DAYS,
    PERFORMANCE_WINDOW_DAYS,
};
use crate::storage::analytics::TechnicalZoneStats;
use chrono::{Duration, Local, NaiveDate};

impl Database {
    /// 最近 `window_days` 天的跑步五维能力分析。
    pub fn ability_profile(&self, window_days: i64) -> Result<RunningAbilityProfile> {
        self.ability_profile_ending(window_days, Local::now().date_naive())
    }

    pub fn ability_profile_ending(
        &self,
        window_days: i64,
        today: NaiveDate,
    ) -> Result<RunningAbilityProfile> {
        let days = window_days.clamp(14, 365);
        let start = today - Duration::days(days - 1);

        let perf = self.performance_summary_ending(today)?;
        let current_power: Option<f64> = self
            .conn
            .query_row(
                "SELECT current_power FROM daily_performance
                 WHERE date <= ?1 AND current_power IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                [today.to_string()],
                |row| row.get(0),
            )
            .optional()?;
        let fitness_ctl: Option<f64> = self
            .conn
            .query_row(
                "SELECT fitness FROM daily_performance
                 WHERE date <= ?1 AND fitness IS NOT NULL
                 ORDER BY date DESC LIMIT 1",
                [today.to_string()],
                |row| row.get(0),
            )
            .optional()?;

        let taper = self.taper_reference(today).ok();
        let review = self.running_review(start, today).ok();
        let threshold = self.lactate_threshold_ending(today).ok();
        let technical = self.technical_stats_ending(days, today).ok();

        let best_short_power = perf
            .efforts
            .iter()
            .filter(|e| e.distance_m <= 5_100.0)
            .map(|e| e.power)
            .fold(None, |acc: Option<f64>, p| {
                Some(acc.map_or(p, |a| a.max(p)))
            });
        let best_threshold_power = perf
            .efforts
            .iter()
            .filter(|e| (9_500.0..=16_000.0).contains(&e.distance_m))
            .map(|e| e.power)
            .fold(None, |acc: Option<f64>, p| {
                Some(acc.map_or(p, |a| a.max(p)))
            });

        let longest_run_km = self.longest_run_km_between(start, today)?;
        let (stable_ratio, aerobic_efficiency) =
            self.stable_and_efficiency_between(start, today)?;

        let (road_cv, treadmill_cv, speed_min, threshold_min, aerobic_min, decoupling) =
            if let Some(rev) = review {
                let road_cv =
                    median_pct(rev.road_stability.iter().map(|w| w.median_cv_pct).collect());
                let tread_cv = median_pct(
                    rev.treadmill_stability
                        .iter()
                        .map(|w| w.median_cv_pct)
                        .collect(),
                );
                let mut aerobic = 0.0;
                let mut threshold_m = 0.0;
                let mut speed_m = 0.0;
                for zone in rev.pace_zones {
                    let mins = zone.seconds as f64 / 60.0;
                    match zone.key {
                        "easy" | "marathon" => aerobic += mins,
                        "threshold" | "anaerobic" => threshold_m += mins,
                        "interval" | "repetition" => speed_m += mins,
                        _ => {}
                    }
                }
                (
                    road_cv,
                    tread_cv,
                    speed_m,
                    threshold_m,
                    aerobic,
                    rev.median_decoupling_pct,
                )
            } else {
                (None, None, 0.0, 0.0, 0.0, None)
            };

        let (vertical_ratio_pct, duty_factor, cadence_spm, balance_delta) =
            if let Some(tech) = technical {
                weighted_kinematics(&tech.zones)
            } else {
                (None, None, None, None)
            };

        let weeks = (days as f64 / 7.0).max(1.0);
        let _ = (FITNESS_TAU_DAYS, PERFORMANCE_WINDOW_DAYS);
        Ok(evaluate_ability_profile(AbilityInput {
            current_power,
            performance_power: perf.power,
            best_short_power,
            best_threshold_power,
            threshold_pace_sec_km: threshold.and_then(|t| t.pace).map(|r| r.value),
            weekly_distance_km: taper.and_then(|t| {
                t.baseline_weekly_meters.map(|m| m / 1000.0).or_else(|| {
                    (t.recent_seven_day_meters > 0.0).then_some(t.recent_seven_day_meters / 1000.0)
                })
            }),
            longest_run_km,
            fitness_ctl,
            durability_decoupling_pct: decoupling,
            road_pace_cv_pct: road_cv,
            treadmill_pace_cv_pct: treadmill_cv,
            stable_ratio,
            aerobic_efficiency,
            vertical_ratio_pct,
            duty_factor,
            cadence_spm,
            ground_contact_balance_delta_pct: balance_delta,
            speed_zone_minutes: speed_min / weeks,
            threshold_zone_minutes: threshold_min / weeks,
            aerobic_zone_minutes: aerobic_min / weeks,
        }))
    }

    fn longest_run_km_between(&self, start: NaiveDate, end: NaiveDate) -> Result<Option<f64>> {
        let (from, to) = (start.to_string(), end.to_string());
        let (lower, upper) = super::utc_bounds_or_unbounded(&from, &to);
        let meters: Option<f64> = self.conn.query_row(
            "SELECT MAX(distance_meters) FROM workouts_visible
             WHERE start_time >= ?3 AND start_time < ?4
               AND date(start_time, 'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(workout_type_override, workout_type) IN ('run', 'treadmill', 'trail_running')
               AND distance_meters > 0",
            params![from, to, lower, upper],
            |row| row.get(0),
        )?;
        Ok(meters.filter(|m| *m > 0.0).map(|m| m / 1000.0))
    }

    fn stable_and_efficiency_between(
        &self,
        start: NaiveDate,
        end: NaiveDate,
    ) -> Result<(Option<f64>, Option<f64>)> {
        let (from, to) = (start.to_string(), end.to_string());
        let mut stmt = self.conn.prepare(
            "SELECT a.stable_seconds,
                    COALESCE(NULLIF(w.moving_seconds, 0),
                        CAST(ROUND((julianday(w.end_time) - julianday(w.start_time)) * 86400) AS INTEGER)),
                    a.aerobic_efficiency
             FROM workout_analytics a
             JOIN workouts_visible w ON w.workout_id = a.workout_id
             WHERE date(w.start_time, 'localtime') BETWEEN ?1 AND ?2
               AND COALESCE(w.workout_type_override, w.workout_type) IN ('run', 'treadmill', 'trail_running')
               AND NOT EXISTS (SELECT 1 FROM workout_local_state s WHERE s.workout_id = w.workout_id AND s.exclude_from_performance = 1)",
        )?;
        let rows = stmt.query_map(params![from, to], |row| {
            Ok((
                row.get::<_, Option<i64>>(0)?,
                row.get::<_, Option<i64>>(1)?,
                row.get::<_, Option<f64>>(2)?,
            ))
        })?;
        let mut stable_sum = 0.0;
        let mut total_sum = 0.0;
        let mut eff_sum = 0.0;
        let mut eff_count = 0usize;
        for row in rows {
            let (stable, total, eff) = row?;
            if let (Some(st), Some(tot)) = (stable, total) {
                if tot > 0 && st >= 0 {
                    stable_sum += st.min(tot) as f64;
                    total_sum += tot as f64;
                }
            }
            if let Some(e) = eff.filter(|v| v.is_finite() && *v > 0.0) {
                eff_sum += e;
                eff_count += 1;
            }
        }
        let ratio = (total_sum > 0.0).then_some((stable_sum / total_sum).clamp(0.0, 1.0));
        let avg_eff = (eff_count > 0).then_some(eff_sum / eff_count as f64);
        Ok((ratio, avg_eff))
    }
}

fn median_pct(mut values: Vec<f64>) -> Option<f64> {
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

fn weighted_kinematics(
    zones: &[TechnicalZoneStats],
) -> (Option<f64>, Option<f64>, Option<f64>, Option<f64>) {
    let mut vr_sum = 0.0;
    let mut vr_w = 0.0;
    let mut df_sum = 0.0;
    let mut df_w = 0.0;
    let mut cad_sum = 0.0;
    let mut cad_w = 0.0;
    let mut bal_sum = 0.0;
    let mut bal_w = 0.0;

    for zone in zones {
        // 以常见有氧与阈值区间为主权重。
        let zone_weight = match zone.key.as_str() {
            "easy" | "marathon" | "threshold" => 1.5,
            "anaerobic" => 1.0,
            _ => 0.5,
        };
        let samples = (zone.workouts as f64).max(1.0) * zone_weight;
        if let Some(vr) = zone
            .vertical_ratio_pct
            .filter(|v| v.is_finite() && *v > 0.0)
        {
            vr_sum += vr * samples;
            vr_w += samples;
        }
        if let (Some(gct), Some(cad)) = (
            zone.ground_contact_ms.filter(|v| v.is_finite() && *v > 0.0),
            zone.cadence_spm.filter(|v| v.is_finite() && *v > 0.0),
        ) {
            // 双脚步频下完整步幅周期 = 2 × 单步时间。
            let stride_ms = 120_000.0 / cad;
            if stride_ms > 0.0 {
                df_sum += (gct / stride_ms) * samples;
                df_w += samples;
            }
        }
        if let Some(cad) = zone.cadence_spm.filter(|v| v.is_finite() && *v > 0.0) {
            cad_sum += cad * samples;
            cad_w += samples;
        }
        if let (Some(left), Some(right)) = (
            zone.ground_contact_balance_left_pct,
            zone.ground_contact_balance_right_pct,
        ) {
            bal_sum += (left - right).abs() * samples;
            bal_w += samples;
        }
    }

    (
        (vr_w > 0.0).then_some(vr_sum / vr_w),
        (df_w > 0.0).then_some(df_sum / df_w),
        (cad_w > 0.0).then_some(cad_sum / cad_w),
        (bal_w > 0.0).then_some(bal_sum / bal_w),
    )
}
