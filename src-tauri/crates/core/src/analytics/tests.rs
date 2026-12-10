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
fn steady_seven_second_samples_produce_power_without_bridging_pauses() {
    let sample = |offset| {
        TrainingSample::new(offset)
            .with_speed(3.0)
            .with_heart_rate(150.0)
    };
    let sampled: Vec<_> = (0..=595).step_by(7).map(sample).collect();
    let steady = instant_power(&sampled, thresholds());
    assert_close(steady.gap_pace_sec_km.unwrap(), 333.3, 0.1);
    assert_eq!(steady.stable_seconds, 595);

    let interrupted = [0, 5, 175, 180].map(sample);
    let result = instant_power(&interrupted, thresholds());
    assert_eq!(result.power, None);
    assert_eq!(result.stable_seconds, 0);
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
fn cardiac_drift_reduces_instant_power() {
    let steady = instant_power(&run(600, 3.0, 160.0, 0.0), thresholds());
    let mut drifting = run(600, 3.0, 155.0, 0.0);
    for sample in &mut drifting {
        let progress = sample.offset_seconds as f64 / 600.0;
        sample.heart_rate = Some(155.0 + 10.0 * progress);
    }
    let drifting = instant_power(&drifting, thresholds());
    assert!(
        drifting.power.expect("drifting power") < steady.power.expect("steady power"),
        "heart-rate drift should reduce the estimated power"
    );
}

#[test]
fn current_power_weights_recent_more() {
    let history = [
        DatedPower {
            days_ago: 30.0,
            power: 40.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 7.0,
            power: 55.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 1.0,
            power: 60.0,
            quality: 1.0,
        },
    ];
    let power = current_power(&history).expect("three sessions over 29 days");
    assert_close(power, 55.7, 0.05);
}

#[test]
fn current_power_downweights_low_confidence_and_short_stable_data() {
    // 最近一次质量差（低置信、稳定段短），当前跑力被更旧的高质量读数拉近。
    let mixed = [
        DatedPower {
            days_ago: 1.0,
            power: 70.0,
            quality: 0.1,
        },
        DatedPower {
            days_ago: 10.0,
            power: 55.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 20.0,
            power: 55.0,
            quality: 1.0,
        },
    ];
    let power = current_power(&mixed).expect("three qualifying sessions");
    assert!(
        power < 65.0,
        "a weak recent session should not dominate: {power}"
    );

    // 质量乘子为零的样本被剔除，剩下的凑不够最少次数。
    let with_zero = [
        DatedPower {
            days_ago: 1.0,
            power: 90.0,
            quality: 0.0,
        },
        DatedPower {
            days_ago: 5.0,
            power: 55.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 15.0,
            power: 55.0,
            quality: 1.0,
        },
    ];
    assert!(current_power(&with_zero).is_none());
}

#[test]
fn power_quality_factor_combines_confidence_and_stable_minutes() {
    // 稳定满 30 分钟封顶：更长的稳定数据不再加分。
    assert_close(power_quality_factor(Confidence::High, 1_800), 1.0, 1e-9);
    assert_close(power_quality_factor(Confidence::High, 3_600), 1.0, 1e-9);
    assert_close(power_quality_factor(Confidence::Medium, 3_600), 0.6, 1e-9);
    // 低置信 + 稳定 15 分钟 = 0.3 × 0.5。
    assert_close(power_quality_factor(Confidence::Low, 900), 0.15, 1e-9);
}

#[test]
fn power_qualification_needs_stable_duration_and_distance() {
    let long = instant_power(&run(3_600, 3.0, 150.0, 0.0), thresholds());
    assert!(long.stable_seconds >= 600);
    assert!(power_qualified(&long, Some(3_600), Some(7_200.0)));

    // 稳定段不足 10 分钟、总时长不足 15 分钟、距离不足 2 公里都不给。
    let short = instant_power(&run(300, 3.0, 150.0, 0.0), thresholds());
    assert!(!power_qualified(&short, Some(1_200), Some(3_600.0)));
    assert!(!power_qualified(&long, Some(600), Some(7_200.0)));
    assert!(!power_qualified(&long, Some(3_600), Some(1_500.0)));
    // 汇总缺时长或缺距离时按不够格处理。
    assert!(!power_qualified(&long, None, Some(7_200.0)));
    assert!(!power_qualified(&long, Some(3_600), None));
}

#[test]
fn current_power_needs_three_sessions_and_two_weeks() {
    assert!(current_power(&[
        DatedPower {
            days_ago: 1.0,
            power: 50.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 3.0,
            power: 52.0,
            quality: 1.0,
        },
    ])
    .is_none());

    let same_week = [
        DatedPower {
            days_ago: 0.0,
            power: 50.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 2.0,
            power: 51.0,
            quality: 1.0,
        },
        DatedPower {
            days_ago: 5.0,
            power: 52.0,
            quality: 1.0,
        },
    ];
    assert!(current_power(&same_week).is_none());
}

#[test]
fn trimp_integrates_samples() {
    let samples = run(3600, 3.0, 150.0, 0.0);
    let value = trimp(3600, Some(150.0), &samples, thresholds()).expect("trimp");
    assert!((90.0..=115.0).contains(&value), "unexpected trimp {value}");
    // 展示负荷就是原始 TRIMP 取整，不再映射到 0–1000。
    assert!((90.0..=115.0).contains(&(display_load(value) as f64)));
}

#[test]
fn trimp_falls_back_to_average_heart_rate() {
    let value = trimp(3600, Some(150.0), &[], thresholds()).expect("fallback trimp");
    assert!((90.0..=115.0).contains(&value));
}

#[test]
fn trimp_uses_full_duration_when_heart_rate_coverage_is_sparse() {
    let half = run(300, 3.0, 150.0, 0.0);
    let full = run(600, 3.0, 150.0, 0.0);
    let expected = trimp(600, Some(150.0), &full, thresholds()).unwrap();
    assert_eq!(trimp(600, Some(150.0), &half, thresholds()), Some(expected));
    assert_eq!(trimp(600, None, &half, thresholds()), None);

    // A watch may keep its timestamps running while the moving clock is paused.
    let sparse = [full[0], full[120]];
    assert_eq!(trimp(600, None, &sparse, thresholds()), None);
    assert_eq!(
        trimp(300, None, &full, thresholds()),
        trimp(300, None, &half, thresholds())
    );
}

#[test]
fn trimp_rejects_invalid_thresholds() {
    let invalid = AthleteThresholds {
        max_hr: 150.0,
        resting_hr: 150.0,
    };
    assert!(trimp(600, Some(140.0), &[], invalid).is_none());
}

fn baseline(median: f64, sigma: f64) -> RecoveryBaseline {
    RecoveryBaseline { median, sigma }
}

#[test]
fn recovery_average_day_scores_sixty_five() {
    let score = recovery(RecoveryInput {
        sleep_minutes: Some(420.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(60.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(50.0),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(score.score, Some(65));
    assert_eq!(score.fully_recovered, Some(false));
    assert!(!score.partial);
}

#[test]
fn recovery_moves_twelve_points_per_sigma() {
    let better = recovery(RecoveryInput {
        sleep_minutes: Some(440.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(63.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(48.5),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(better.score, Some(77));
    assert_eq!(better.fully_recovered, Some(true));

    let worse = recovery(RecoveryInput {
        sleep_minutes: Some(400.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(57.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(51.5),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(worse.score, Some(53));
    assert_eq!(worse.fully_recovered, Some(false));
}

#[test]
fn recovery_caps_extreme_days_at_two_point_five_sigma() {
    let extreme = recovery(RecoveryInput {
        sleep_minutes: Some(600.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(120.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(30.0),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(extreme.score, Some(91));
}

#[test]
fn recovery_reweights_missing_components_and_flags_partial() {
    // 缺睡眠时长：两项心率信号按 0.75 重新归一。
    let without_sleep = recovery(RecoveryInput {
        sleep_minutes: None,
        sleep_baseline: None,
        sleep_hrv: Some(63.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(50.0),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(without_sleep.score, Some(71));
    assert!(without_sleep.partial);

    // 只有睡眠时长的日子也给分，但判定不了完全恢复。
    let sleep_only = recovery(RecoveryInput {
        sleep_minutes: Some(440.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        ..RecoveryInput::default()
    });
    assert_eq!(sleep_only.score, Some(77));
    assert_eq!(sleep_only.fully_recovered, None);

    // 三个分项都缺：没有分数。
    assert_eq!(recovery(RecoveryInput::default()).score, None);
}

#[test]
fn personal_baseline_needs_fourteen_observations_and_floors_sigma() {
    let flat = vec![60.0; 14];
    let baseline = personal_baseline(&flat, 3.0).expect("14 identical readings");
    assert_close(baseline.median, 60.0, 1e-9);
    // MAD 为 0 时退到下限，非常稳定的人不会把 z 分放大。
    assert_close(baseline.sigma, 3.0, 1e-9);

    assert!(personal_baseline(&flat[..13], 3.0).is_none());

    // 51..=65 共 15 个读数：中位 58，MAD 4 → sigma ≈ 5.93，高于下限。
    let spread: Vec<f64> = (51..=65).map(f64::from).collect();
    let baseline = personal_baseline(&spread, 1.0).expect("15 readings");
    assert_close(baseline.median, 58.0, 1e-9);
    assert_close(baseline.sigma, 5.93, 0.01);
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
    assert!(last.fatigue > last.fitness);
    assert!(last.form < 0.0);
    assert_close(last.form, last.fitness - last.fatigue, 1e-9);

    let rested = BanisterState {
        fitness: last.fitness,
        fatigue: last.fatigue,
    }
    .advance(0.0);
    assert!(rested.fitness < last.fitness);
    assert!(rested.fatigue < last.fatigue);
    assert!(rested.form() > last.form);
    let steady = fitness_series(&[100.0; 720]);
    let steady = steady.last().unwrap();
    assert_close(steady.fitness, 100.0, 0.001);
    assert_close(steady.fatigue, 100.0, 0.001);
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

#[test]
fn rolling_loop_hill_course_does_not_cancel_to_zero_grade_effect() {
    let flat = instant_power(&run(600, 3.0, 150.0, 0.0), thresholds());
    // 往返起伏路线：前 300s 上坡 6%，后 300s 下坡 6%，起终点海拔相同（净高差 0）。
    let mut hilly = Vec::new();
    let mut alt = 0.0;
    for offset in (0..=600).step_by(5) {
        let slope = if offset <= 300 { 0.06 } else { -0.06 };
        hilly.push(
            TrainingSample::new(offset)
                .with_speed(3.0)
                .with_heart_rate(150.0)
                .with_altitude(alt),
        );
        alt += 3.0 * 5.0 * slope;
    }
    let hilly_power = instant_power(&hilly, thresholds());
    // Minetti 代谢代价曲线在起伏地形净平均代价 > 1.0（上坡代价比同坡度下坡节约更陡）。
    assert!(
        hilly_power.gap_pace_sec_km.unwrap() < flat.gap_pace_sec_km.unwrap(),
        "rolling hill {:?} should have faster equivalent flat pace than flat {:?}",
        hilly_power.gap_pace_sec_km,
        flat.gap_pace_sec_km
    );
}

#[test]
fn prediction_kinematics_penalizes_high_cardiac_decoupling_and_low_volume_on_marathon() {
    let durable = predict_distance_with_kinematics(
        42_195.0,
        50.0,
        PredictionKinematics {
            base_exponent: 1.06,
            median_decoupling_pct: Some(2.0),
            weekly_km: Some(65.0),
            longest_run_m: 30_000.0,
        },
    )
    .unwrap();
    let fragile = predict_distance_with_kinematics(
        42_195.0,
        50.0,
        PredictionKinematics {
            base_exponent: 1.06,
            median_decoupling_pct: Some(10.0),
            weekly_km: Some(20.0),
            longest_run_m: 15_000.0,
        },
    )
    .unwrap();
    assert!(
        fragile > durable + 300.0,
        "high decoupling + low weekly mileage ({fragile}s) should predict noticeably slower than durable ({durable}s)"
    );
}

#[test]
fn effective_prediction_power_combines_current_and_performance_power() {
    assert_eq!(
        effective_prediction_power(Some(50.0), Some(40.0)),
        Some(46.5)
    );
    assert_eq!(effective_prediction_power(Some(45.0), None), Some(45.0));
    assert_eq!(effective_prediction_power(None, Some(52.0)), Some(52.0));
    assert_eq!(effective_prediction_power(None, None), None);
}

#[test]
fn gap_handles_one_hz_slow_hilly_and_rolling_runs() {
    let mut hilly_one_hz = Vec::new();
    let mut alt = 0.0;
    for offset in 0..=1200 {
        let slope = if offset <= 600 { 0.12 } else { -0.12 };
        hilly_one_hz.push(
            TrainingSample::new(offset)
                .with_speed(1.6)
                .with_heart_rate(155.0)
                .with_altitude(alt),
        );
        alt += 1.6 * slope;
    }
    let hilly_power = instant_power(&hilly_one_hz, thresholds());
    let hilly_gap = hilly_power
        .gap_pace_sec_km
        .expect("1Hz slow hilly run should integrate GAP over >=20m grade chunks");
    assert!(
        hilly_gap < 600.0,
        "12% steep out-and-back at 1.6 m/s should convert meaningfully faster than 625 s/km, got {hilly_gap}"
    );

    let mut jitter_flat = Vec::new();
    for offset in 0..=600 {
        let jitter = if offset % 2 == 0 { 1.5 } else { -1.5 };
        jitter_flat.push(
            TrainingSample::new(offset)
                .with_speed(3.0)
                .with_heart_rate(150.0)
                .with_altitude(100.0 + jitter),
        );
    }
    let jitter_power = instant_power(&jitter_flat, thresholds());
    assert_close(jitter_power.gap_pace_sec_km.unwrap(), 333.3, 5.0);
}

#[test]
fn duty_factor_uses_full_stride_cycle_in_economy_factor() {
    let build_with_gct = |gct_ms: f64| {
        (0..=600)
            .step_by(5)
            .map(|offset| TrainingSample {
                offset_seconds: offset,
                speed_mps: Some(3.2),
                heart_rate: Some(150.0),
                altitude_m: Some(0.0),
                cadence_spm: Some(180.0),
                ground_contact_ms: Some(gct_ms),
                vertical_oscillation_mm: Some(85.0),
            })
            .collect::<Vec<_>>()
    };
    let light_contact = instant_power(&build_with_gct(220.0), thresholds());
    let heavy_contact = instant_power(&build_with_gct(270.0), thresholds());
    assert!(
        light_contact.power.unwrap() > heavy_contact.power.unwrap(),
        "lower stride duty factor ({:?}) should score higher economy power than heavy contact ({:?})",
        light_contact.power,
        heavy_contact.power
    );
}

#[test]
fn negative_split_run_is_not_penalized_as_cardiac_drift() {
    let mut progressive = Vec::new();
    for offset in (0..=1800).step_by(5) {
        let (speed, hr) = if offset < 300 {
            (2.5, 125.0)
        } else if offset <= 1050 {
            (3.0, 145.0)
        } else {
            (3.45, 160.0)
        };
        progressive.push(
            TrainingSample::new(offset)
                .with_speed(speed)
                .with_heart_rate(hr),
        );
    }
    let drift_neg_split = power::cardiac_drift(&progressive);
    assert!(
        drift_neg_split <= 0.0,
        "progressive negative split improves Pa:HR ratio and must not register positive drift, got {drift_neg_split}"
    );

    let mut true_drift = Vec::new();
    for offset in (0..=1800).step_by(5) {
        let hr = if offset < 300 {
            125.0
        } else if offset <= 1050 {
            145.0
        } else {
            165.0
        };
        true_drift.push(
            TrainingSample::new(offset)
                .with_speed(3.0)
                .with_heart_rate(hr),
        );
    }
    let drift_positive = power::cardiac_drift(&true_drift);
    assert!(
        drift_positive > 0.08,
        "constant-speed HR rise must register >8% drift, got {drift_positive}"
    );
}

#[test]
fn oversleeping_is_capped_and_fully_recovered_matches_calibrated_threshold() {
    let suppressed_hrv_with_oversleep = recovery(RecoveryInput {
        sleep_minutes: Some(600.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(57.0),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(51.5),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(suppressed_hrv_with_oversleep.score, Some(59));
    assert_eq!(suppressed_hrv_with_oversleep.fully_recovered, Some(false));

    let threshold_ready = recovery(RecoveryInput {
        sleep_minutes: Some(420.0),
        sleep_baseline: Some(baseline(420.0, 20.0)),
        sleep_hrv: Some(61.8),
        hrv_baseline: Some(baseline(60.0, 3.0)),
        resting_hr: Some(49.4),
        rhr_baseline: Some(baseline(50.0, 1.5)),
    });
    assert_eq!(threshold_ready.score, Some(FULLY_RECOVERED_MIN_SCORE));
    assert_eq!(threshold_ready.fully_recovered, Some(true));
}

#[test]
fn marathon_prediction_reflects_low_mileage_even_with_low_decoupling() {
    let prepared = predict_distance_with_kinematics(
        42_195.0,
        45.0,
        PredictionKinematics {
            base_exponent: 1.06,
            median_decoupling_pct: Some(2.0),
            weekly_km: Some(70.0),
            longest_run_m: 32_000.0,
        },
    )
    .unwrap();
    let low_mileage = predict_distance_with_kinematics(
        42_195.0,
        45.0,
        PredictionKinematics {
            base_exponent: 1.06,
            median_decoupling_pct: Some(2.0),
            weekly_km: Some(22.0),
            longest_run_m: 16_000.0,
        },
    )
    .unwrap();
    assert!(
        low_mileage > prepared + 700.0,
        "low-volume marathon ({low_mileage}s) must predict noticeably slower than high-volume prepared ({prepared}s) even with 2% decoupling"
    );
}
