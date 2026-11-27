use super::*;

fn thresholds() -> AthleteThresholds {
    AthleteThresholds {
        max_hr: 190.0,
        resting_hr: 60.0,
    }
}

/// 生成每 5 秒一个采样的一段跑。
fn run(
    duration_seconds: i64,
    speed_mps: f64,
    heart_rate: f64,
    grade_pct: f64,
) -> Vec<TrainingSample> {
    let mut samples = Vec::new();
    let mut distance = 0.0;
    for offset in (0..=duration_seconds).step_by(5) {
        let altitude = distance * grade_pct / 100.0;
        samples.push(
            TrainingSample::new(offset)
                .with_speed(speed_mps)
                .with_heart_rate(heart_rate)
                .with_altitude(altitude),
        );
        distance += speed_mps * 5.0;
    }
    samples
}

fn assert_close(actual: f64, expected: f64, tolerance: f64) {
    assert!(
        (actual - expected).abs() <= tolerance,
        "expected {expected} ± {tolerance}, got {actual}"
    );
}

#[test]
fn flat_run_gets_high_confidence_power() {
    let result = instant_power(&run(600, 3.0, 150.0, 0.0), thresholds());
    let power = result.power.expect("flat steady run should produce power");
    assert!((40.0..=80.0).contains(&power), "unexpected power {power}");
    assert_eq!(result.confidence, Confidence::High);
    assert!(result.stable_seconds >= 540);
    assert_close(result.gap_pace_sec_km.unwrap(), 333.3, 2.0);
}

#[test]
fn pace_zone_index_picks_containing_or_nearest_zone() {
    let zones = training_paces(50.0);
    assert_eq!(zones.len(), 6);
    let easy = zones[0];
    let repetition = zones[5];
    assert_eq!(
        pace_zone_index(&zones, (easy.fast_sec_km + easy.slow_sec_km) / 2.0),
        Some(0)
    );
    assert_eq!(
        pace_zone_index(
            &zones,
            (repetition.fast_sec_km + repetition.slow_sec_km) / 2.0
        ),
        Some(5)
    );
    assert_eq!(pace_zone_index(&zones, easy.slow_sec_km + 120.0), Some(0));
    assert_eq!(
        pace_zone_index(&zones, repetition.fast_sec_km - 30.0),
        Some(5)
    );
    assert_eq!(pace_zone_index(&[], 300.0), None);
}

#[test]
fn unstable_run_has_no_power() {
    let mut samples = Vec::new();
    for offset in (0..=600).step_by(5) {
        let fast = (offset / 5) % 2 == 0;
        samples.push(
            TrainingSample::new(offset)
                .with_speed(if fast { 4.5 } else { 2.0 })
                .with_heart_rate(if fast { 175.0 } else { 130.0 }),
        );
    }
    let result = instant_power(&samples, thresholds());
    assert!(result.power.is_none());
    assert_eq!(result.stable_seconds, 0);
    assert_eq!(result.confidence, Confidence::Low);
}

#[test]
fn uphill_adjustment_raises_power() {
    let flat = instant_power(&run(600, 3.0, 150.0, 0.0), thresholds());
    let uphill = instant_power(&run(600, 3.0, 150.0, 4.0), thresholds());
    let flat_power = flat.power.expect("flat power");
    let uphill_power = uphill.power.expect("uphill power");
    assert!(
        uphill_power > flat_power,
        "uphill {uphill_power} should beat flat {flat_power}"
    );
    assert!(uphill.gap_pace_sec_km.unwrap() < flat.gap_pace_sec_km.unwrap());
}

#[test]
fn current_power_weights_recent_more() {
    let history = [
        DatedPower {
            days_ago: 30.0,
            power: 40.0,
        },
        DatedPower {
            days_ago: 7.0,
            power: 55.0,
        },
        DatedPower {
            days_ago: 1.0,
            power: 60.0,
        },
    ];
    let power = current_power(&history).expect("three sessions over 29 days");
    assert!(power > 55.0, "recent sessions should dominate: {power}");
    assert!(power < 60.0);
}

#[test]
fn current_power_needs_three_sessions_and_two_weeks() {
    assert!(current_power(&[
        DatedPower {
            days_ago: 1.0,
            power: 50.0,
        },
        DatedPower {
            days_ago: 3.0,
            power: 52.0,
        },
    ])
    .is_none());

    let same_week = [
        DatedPower {
            days_ago: 0.0,
            power: 50.0,
        },
        DatedPower {
            days_ago: 2.0,
            power: 51.0,
        },
        DatedPower {
            days_ago: 5.0,
            power: 52.0,
        },
    ];
    assert!(current_power(&same_week).is_none());
}

#[test]
fn trimp_integrates_samples() {
    let samples = run(3600, 3.0, 150.0, 0.0);
    let value = trimp(3600, Some(150.0), &samples, thresholds()).expect("trimp");
    assert!((90.0..=115.0).contains(&value), "unexpected trimp {value}");
    assert!((360..=460).contains(&display_load(value)));
}

#[test]
fn trimp_falls_back_to_average_heart_rate() {
    let value = trimp(3600, Some(150.0), &[], thresholds()).expect("fallback trimp");
    assert!((90.0..=115.0).contains(&value));
}

#[test]
fn trimp_rejects_invalid_thresholds() {
    let invalid = AthleteThresholds {
        max_hr: 150.0,
        resting_hr: 150.0,
    };
    assert!(trimp(600, Some(140.0), &[], invalid).is_none());
}

#[test]
fn recovery_full_score_is_one_hundred() {
    let score = recovery(RecoveryInput {
        sleep_minutes: Some(420.0),
        sleep_hrv: Some(60.0),
        hrv_baseline: Some(60.0),
        resting_hr: Some(50.0),
        rhr_baseline: Some(50.0),
        previous_day_trimp: Some(80.0),
        chronic_daily_trimp: Some(100.0),
    });
    assert_eq!(score.score, Some(100));
    assert_eq!(score.fully_recovered, Some(true));
    assert!(!score.partial);
}

#[test]
fn recovery_penalizes_high_previous_load() {
    let score = recovery(RecoveryInput {
        sleep_minutes: Some(420.0),
        sleep_hrv: Some(60.0),
        hrv_baseline: Some(60.0),
        resting_hr: Some(50.0),
        rhr_baseline: Some(50.0),
        previous_day_trimp: Some(200.0),
        chronic_daily_trimp: Some(100.0),
    });
    assert_eq!(score.score, Some(80));
    assert_eq!(score.load_adjustment, Some(-10.0));
}

#[test]
fn recovery_without_hrv_renormalizes_and_marks_partial() {
    let score = recovery(RecoveryInput {
        sleep_minutes: Some(420.0),
        sleep_hrv: None,
        hrv_baseline: None,
        resting_hr: Some(50.0),
        rhr_baseline: Some(50.0),
        previous_day_trimp: Some(80.0),
        chronic_daily_trimp: Some(100.0),
    });
    assert_eq!(score.score, Some(100));
    assert!(score.partial);
    assert!(score.hrv_score.is_none());
}

#[test]
fn recovery_requires_sleep() {
    let score = recovery(RecoveryInput {
        sleep_minutes: None,
        sleep_hrv: Some(60.0),
        hrv_baseline: Some(60.0),
        ..RecoveryInput::default()
    });
    assert_eq!(score.score, None);
    assert_eq!(score.fully_recovered, None);
}

#[test]
fn recovery_summary_ignores_missing_days() {
    let summary = recovery_summary(&[Some(true), Some(false), None, Some(true)]);
    assert_eq!(summary.fully_recovered_days, 2);
    assert_eq!(summary.days_with_data, 3);
    assert_eq!(summary.ratio, Some(67.0));
}

#[test]
fn fitness_fatigue_decay_and_form() {
    let series = fitness_series(&[100.0; 10]);
    let last = series.last().expect("ten days");
    assert!(last.fitness > 0.0);
    assert!(last.fatigue > 0.0);
    assert!(last.fitness > last.fatigue);
    assert_close(last.form, last.fitness - last.fatigue, 1e-9);

    let rested = BanisterState {
        fitness: last.fitness,
        fatigue: last.fatigue,
    }
    .advance(0.0);
    assert!(rested.fitness < last.fitness);
    assert!(rested.fatigue < last.fatigue);
    assert!(rested.form() > last.form);
}

#[test]
fn vdot_matches_the_daniels_table() {
    // Daniels 表里 5K 20:00 约为 VDOT 49.8，10K 41:30 基本等效。
    let five_k = vdot(5_000.0, 20.0 * 60.0).expect("5K 20:00 is a valid effort");
    assert_close(five_k, 49.8, 0.2);
    let ten_k = vdot(10_000.0, 41.5 * 60.0).expect("10K 41:30 is a valid effort");
    assert_close(ten_k, 49.8, 0.2);
}

#[test]
fn vdot_rejects_implausible_efforts() {
    assert!(vdot(5_000.0, 60.0).is_none());
    assert!(vdot(0.0, 1_200.0).is_none());
    assert!(vdot(5_000.0, f64::NAN).is_none());
}

#[test]
fn predictions_round_trip_the_source_effort() {
    let five_k = vdot(5_000.0, 1_200.0).unwrap();
    let predicted = predict_time(5_000.0, five_k).expect("5K is predictable");
    assert_close(predicted, 1_200.0, 2.0);

    let ten_k = vdot(10_000.0, 2_490.0).unwrap();
    let predicted = predict_time(10_000.0, ten_k).expect("10K is predictable");
    assert_close(predicted, 2_490.0, 3.0);
}

#[test]
fn race_predictions_are_monotonic_and_cover_four_distances() {
    let power = vdot(5_000.0, 1_200.0).unwrap();
    let predictions = race_predictions(power);
    assert_eq!(predictions.len(), 4);
    assert_eq!(predictions[0].distance_m, 5_000.0);
    assert_eq!(predictions[3].distance_m, 42_195.0);
    for pair in predictions.windows(2) {
        assert!(pair[1].time_seconds > pair[0].time_seconds);
    }
    assert!(predictions.iter().all(|item| item.pace_sec_per_km > 120.0));
}

#[test]
fn riegel_exponent_follows_the_athletes_own_curve() {
    // 5K 20:00 -> 10K 41:30，配速衰减约比对固定 1.06 更适合这名跑者。
    let exponent = riegel_exponent(&[(5_000.0, 1_200.0), (10_000.0, 2_490.0)]);
    assert!((1.03..=1.12).contains(&exponent));
    assert!(exponent < 1.06);

    // 证据不足时退回默认值。
    assert_eq!(riegel_exponent(&[(5_000.0, 1_200.0)]), 1.06);

    // 异常衰减被夹到合理范围。
    let clamped = riegel_exponent(&[(5_000.0, 1_200.0), (10_000.0, 6_000.0)]);
    assert!(clamped <= 1.12);
}

#[test]
fn riegel_time_extrapolates_longer_distances_conservatively() {
    let half = riegel_time(10_000.0, 2_400.0, 21_097.5, 1.06).expect("half marathon");
    assert!(
        (5_000.0..=5_600.0).contains(&half),
        "unexpected half {half}"
    );
    let same = riegel_time(10_000.0, 2_400.0, 10_000.0, 1.06).expect("same distance");
    assert_close(same, 2_400.0, 0.01);
    assert!(riegel_time(10_000.0, 2_400.0, 100_000.0, 1.06).is_none());
}

#[test]
fn best_window_picks_the_fastest_consecutive_kilometres() {
    let splits = [
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 330.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 320.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 310.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 300.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 295.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 290.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 400.0,
            duration_seconds: 110.0,
            partial: true,
        },
    ];
    let (distance, seconds) = best_window(&splits, 5_000.0).expect("six full kilometres");
    assert_eq!(distance, 5_000.0);
    // 最后五公里：320 + 310 + 300 + 295 + 290。
    assert_close(seconds, 1_515.0, 0.01);
    assert!(best_window(&splits, 10_000.0).is_none());
}

#[test]
fn best_window_ignores_partial_splits() {
    let splits = [
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 300.0,
            partial: false,
        },
        SplitEffort {
            distance_m: 600.0,
            duration_seconds: 150.0,
            partial: true,
        },
        SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 280.0,
            partial: false,
        },
    ];
    assert!(best_window(&splits, 5_000.0).is_none());
    assert_eq!(best_window(&splits, 1_000.0), Some((1_000.0, 280.0)));
}

#[test]
fn best_window_crosses_the_final_partial_split_for_half_marathon() {
    let mut splits: Vec<SplitEffort> = (0..21)
        .map(|_| SplitEffort {
            distance_m: 1_000.0,
            duration_seconds: 300.0,
            partial: false,
        })
        .collect();
    splits.push(SplitEffort {
        distance_m: 97.5,
        duration_seconds: 29.25,
        partial: true,
    });
    let (distance, seconds) =
        best_window(&splits, 21_097.5).expect("21 full kilometres plus the tail");
    assert_close(distance, 21_097.5, 0.01);
    assert_close(seconds, 21.0 * 300.0 + 29.25, 0.01);
}

#[test]
fn best_window_takes_a_fraction_of_the_crossing_kilometre() {
    let splits = [SplitEffort {
        distance_m: 1_000.0,
        duration_seconds: 300.0,
        partial: false,
    }; 6];
    let (_, seconds) = best_window(&splits, 5_500.0).expect("five and a half kilometres");
    assert_close(seconds, 1_650.0, 0.01);
}

#[test]
fn training_paces_are_ordered_from_easy_to_repetition() {
    let zones = training_paces(50.0);
    assert_eq!(zones.len(), 6);
    assert_eq!(zones[0].key, "easy");
    assert_eq!(zones[5].key, "repetition");
    for zone in &zones {
        assert!(zone.fast_sec_km < zone.slow_sec_km);
    }
    for pair in zones.windows(2) {
        assert!(pair[0].fast_sec_km > pair[1].fast_sec_km);
        assert!(pair[0].slow_sec_km > pair[1].slow_sec_km);
    }
    // VDOT 50 的轻松跑约 5:09/km，乳酸阈值约 4:15/km。
    assert_close(zones[0].fast_sec_km, 309.0, 15.0);
    assert_close(zones[2].fast_sec_km, 255.0, 15.0);
    assert!(training_paces(0.0).is_empty());
}
