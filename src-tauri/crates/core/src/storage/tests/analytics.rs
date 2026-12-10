use super::*;

use chrono::{Datelike, Duration as ChronoDuration, Local, TimeZone};

fn local_start(days_ago: i64) -> DateTime<Utc> {
    let date = Local::now().date_naive() - ChronoDuration::days(days_ago);
    Local
        .from_local_datetime(&date.and_hms_opt(8, 0, 0).expect("valid time"))
        .single()
        .expect("unambiguous local time")
        .with_timezone(&Utc)
}

fn insert_run(db: &Database, workout_id: &str, days_ago: i64, with_hr: bool) {
    // 20 分钟 3.6 公里的稳定配速跑：过了即时跑力的资格线（稳定 10 分钟、
    // 整次 15 分钟、2 公里），能参与跑力与负荷。
    let start = local_start(days_ago);
    let end = start + ChronoDuration::seconds(1200);
    db.insert_workout(&Workout {
        workout_id: workout_id.into(),
        workout_type: "run".into(),
        normalized_type: "run".into(),
        type_source: "string_field".into(),
        effective_type: "run".into(),
        start_time: start,
        end_time: end,
        distance_meters: Some(3600.0),
        avg_hr: with_hr.then_some(150),
        max_hr: with_hr.then_some(190),
        moving_seconds: Some(1200),
        source_scope: SourceScope::Device,
        sample_count: 241,
        ..Default::default()
    })
    .unwrap();

    let samples = (0..=1200)
        .step_by(5)
        .map(|offset| crate::decoder::WorkoutSample {
            timestamp: start + ChronoDuration::seconds(offset),
            heart_rate: with_hr.then_some(150),
            speed: Some(3.0),
            altitude_m: Some(0.0),
            ..Default::default()
        })
        .collect();
    replace_series(db, workout_id, samples, Vec::new());
}

fn seed_daily_context(db: &Database) {
    let today = Local::now().date_naive();
    for days_ago in 0..30 {
        let date = (today - ChronoDuration::days(days_ago)).to_string();
        for (metric, unit, value) in [
            ("sleep_hrv", "ms", 60.0),
            ("hrv_baseline", "ms", 60.0),
            ("resting_hr", "bpm", 55.0),
            ("rhr_baseline", "bpm", 55.0),
        ] {
            db.conn
                .execute(
                    "INSERT INTO daily_metrics(date, metric, value, unit, source_scope)
                     VALUES(?1, ?2, ?3, ?4, 'device')",
                    params![date, metric, value, unit],
                )
                .unwrap();
        }
        let end = local_start(days_ago) + ChronoDuration::hours(-1);
        db.conn
            .execute(
                "INSERT INTO sleep_sessions
                    (sleep_id, start_time, end_time, score, duration_minutes, deep_minutes,
                     light_minutes, rem_minutes, awake_minutes, source_scope)
                 VALUES(?1, ?2, ?3, 80, 420, 90, 240, 70, 20, 'device')",
                params![
                    format!("sleep-{days_ago}"),
                    (end - ChronoDuration::minutes(420)).to_rfc3339(),
                    end.to_rfc3339()
                ],
            )
            .unwrap();
    }
}

fn set_technique(db: &Database, workout_id: &str, cadence: f64, stride: f64) {
    db.conn
        .execute(
            "UPDATE workouts SET avg_cadence_spm = ?1, avg_stride_cm = ?2
             WHERE workout_id = ?3",
            params![cadence, stride, workout_id],
        )
        .unwrap();
}

fn insert_sleep_at(
    db: &Database,
    sleep_id: &str,
    days_ago: i64,
    hour: u32,
    minute: u32,
    duration_minutes: i64,
) {
    let date = Local::now().date_naive() - ChronoDuration::days(days_ago);
    let start = Local
        .from_local_datetime(&date.and_hms_opt(hour, minute, 0).unwrap())
        .single()
        .unwrap()
        .with_timezone(&Utc);
    let end = start + ChronoDuration::minutes(duration_minutes);
    db.conn
        .execute(
            "INSERT INTO sleep_sessions
                (sleep_id, start_time, end_time, score, duration_minutes,
                 deep_minutes, light_minutes, rem_minutes, awake_minutes, source_scope)
             VALUES(?1, ?2, ?3, 80, ?4, 90, 240, 70, 20, 'device')",
            params![
                sleep_id,
                start.to_rfc3339(),
                end.to_rfc3339(),
                duration_minutes
            ],
        )
        .unwrap();
}

/// 插入一段按整公里切好分段的跑，`splits` 是每公里的秒数。
fn insert_split_run(db: &Database, workout_id: &str, days_ago: i64, splits: &[i64]) {
    let start = local_start(days_ago);
    let duration: i64 = splits.iter().sum();
    let distance = splits.len() as f64 * 1000.0;
    db.insert_workout(&Workout {
        workout_id: workout_id.into(),
        workout_type: "run".into(),
        normalized_type: "run".into(),
        type_source: "string_field".into(),
        effective_type: "run".into(),
        start_time: start,
        end_time: start + ChronoDuration::seconds(duration),
        distance_meters: Some(distance),
        moving_seconds: Some(duration),
        source_scope: SourceScope::Device,
        ..Default::default()
    })
    .unwrap();

    let mut offset = 0;
    for (index, seconds) in splits.iter().enumerate() {
        let split_start = start + ChronoDuration::seconds(offset);
        let split_end = split_start + ChronoDuration::seconds(*seconds);
        db.conn
            .execute(
                "INSERT INTO workout_splits
                    (workout_id, split_index, start_time, end_time, distance_m,
                     duration_seconds, pace_min_per_km, partial)
                 VALUES(?1, ?2, ?3, ?4, 1000.0, ?5, ?6, 0)",
                params![
                    workout_id,
                    index as i64 + 1,
                    split_start.to_rfc3339(),
                    split_end.to_rfc3339(),
                    seconds,
                    *seconds as f64 / 60.0,
                ],
            )
            .unwrap();
        offset += seconds;
    }
}

#[test]
fn recompute_materializes_workout_and_daily_analytics() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    for (index, days_ago) in [1, 7, 14, 21].into_iter().enumerate() {
        insert_run(&db, &format!("run-{index}"), days_ago, true);
    }

    let analysed = db.recompute_analytics(30).unwrap();
    assert_eq!(analysed, 4);
    assert!(db.analytics_ready().unwrap());

    let workout_rows: i64 = db
        .conn
        .query_row("SELECT COUNT(*) FROM workout_analytics", [], |row| {
            row.get(0)
        })
        .unwrap();
    assert_eq!(workout_rows, 4);

    let summary = db.metric_summary(30).unwrap();
    assert_eq!(summary.workouts, 4);
    assert!((summary.distance_meters - 14400.0).abs() < 0.1);
    assert!(
        summary.current_power.is_some(),
        "four stable runs over 21 days"
    );
    assert!(summary.training_load.is_some());
    // 与基线持平的日子一律 65 分，够不到完全恢复线（≥ 75）。
    assert_eq!(summary.recovery_ratio, Some(0.0));
    assert!((summary.avg_pace_sec_per_km.unwrap() - 333.3).abs() < 1.0);

    // 周均负荷就是原始 TRIMP 的周均值，不再映射到 0–1000。
    let week = db.metric_summary(7).unwrap();
    assert!(week.training_load.is_some() && week.training_load_score.is_some());
    assert!(
        (f64::from(week.training_load_score.unwrap()) - week.training_load.unwrap()).abs() <= 1.0,
        "weekly score {week:?} should equal raw weekly TRIMP"
    );

    let power = db.metric_trend("power", 30).unwrap();
    assert!(!power.is_empty());
    let workout_power = db
        .workout_power("run-0")
        .unwrap()
        .expect("recompute writes one analytics row per workout");
    assert!(workout_power.instant_power.is_some());
    assert!(workout_power.stable_seconds > 0);
    assert!(db.workout_power("missing").unwrap().is_none());
    let distance = db.metric_trend("distance", 30).unwrap();
    assert_eq!(distance.len(), 4);
    let pace = db.metric_trend("pace", 30).unwrap();
    assert_eq!(pace.len(), 4);
    assert!((pace[0].value - 333.3).abs() < 1.0);

    assert_eq!(db.load_distribution(30).unwrap().len(), 30);
    assert_eq!(db.recovery_days(30).unwrap().len(), 30);
    let load_state = db.load_state(30).unwrap();
    assert_eq!(load_state.len(), 30);
    assert!(load_state[28].fitness.is_some());
    assert!(
        load_state[29].fitness.is_none(),
        "today has no completed workout yet"
    );
    let zones = db.training_zones().unwrap();
    assert!(zones.power.is_some());
    assert_eq!(zones.source, "current");
    assert_eq!(zones.zones.len(), 6);
}

#[test]
fn performance_power_uses_the_best_recent_five_kilometres() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "fast-5k", 3, &[240, 239, 238, 241, 242, 260]);
    insert_split_run(&db, "steady-10k", 10, &[250; 10]);

    let performance = db.performance_summary().unwrap();
    let power = performance.power.expect("a recent 5K effort");
    assert!((power - 49.3).abs() < 0.5, "unexpected power {power}");
    let best_5k = performance.best_5k.expect("best 5K");
    assert_eq!(best_5k.duration_seconds, 1200);
    assert!((best_5k.distance_m - 5000.0).abs() < 0.01);
    let best_10k = performance.best_10k.expect("10K from the steady run");
    assert_eq!(best_10k.duration_seconds, 2500);
    assert_eq!(performance.efforts.len(), 3);
    // 全量成绩接口不设窗口：两条跑各贡献 3K / 5K，10K 跑再贡献 10K。
    let all_efforts = db.performance_efforts().unwrap();
    assert_eq!(all_efforts.len(), 5);
    assert!(all_efforts.iter().all(|effort| effort.date.len() == 10));
    assert_eq!(performance.confidence, "medium");
    assert!(performance.riegel_exponent.is_none());
    assert_eq!(performance.predictions.len(), 4);
    assert!(performance
        .predictions
        .iter()
        .all(
            |prediction| prediction.low_seconds <= prediction.time_seconds
                && prediction.time_seconds <= prediction.high_seconds
        ));
    assert!(performance.previous_power.is_none());

    let before_fast_run = db
        .performance_summary_ending(Local::now().date_naive() - ChronoDuration::days(4))
        .unwrap();
    assert_eq!(before_fast_run.best_5k.unwrap().duration_seconds, 1250);

    let trend = db.metric_trend("performance_power", 30).unwrap();
    assert!(!trend.is_empty());
}

#[test]
fn performance_predictions_derive_from_running_power_not_raw_records() {
    let db = Database::in_memory().unwrap();
    let race_date = (Local::now().date_naive() - ChronoDuration::days(10)).to_string();
    let now = Utc::now().to_rfc3339();
    db.conn
        .execute(
            "INSERT INTO races
                (name, race_date, sport, distance_m, priority, result_seconds, notes,
                 created_at, updated_at)
             VALUES('Test 10K', ?1, 'running', 10000.0, 'a', 2700, '', ?2, ?2)",
            params![race_date, now],
        )
        .unwrap();

    // 当存在实时心率跑力时，成绩预测严格跟随当前有效跑力变化，而非机械照抄旧纪录。
    let day = Local::now().date_naive().to_string();
    db.conn
        .execute(
            "INSERT INTO daily_performance (date, current_power, analysis_rev, computed_at)
             VALUES(?1, 55.0, 'test', ?2)",
            params![day, now],
        )
        .unwrap();

    let performance = db.performance_summary().unwrap();
    assert_eq!(performance.efforts.len(), 1);
    assert_eq!(performance.efforts[0].method, "race");
    let pred_power = performance.prediction_power.expect("prediction power");
    assert!(
        pred_power > performance.power.unwrap(),
        "prediction power {pred_power} should reflect higher current power"
    );
    let ten_k = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 10000.0).abs() < 0.01)
        .expect("10K prediction");
    assert_eq!(ten_k.source, "power");
    assert!(
        ten_k.time_seconds < 2700,
        "higher effective power ({pred_power}) should predict faster than raw historical 2700s, got {}",
        ten_k.time_seconds
    );
    assert!(ten_k.low_seconds < ten_k.time_seconds);
    assert!(ten_k.high_seconds > ten_k.time_seconds);
    assert_eq!(performance.confidence, "high");
}

#[test]
fn performance_predictions_keep_long_distances_conservative() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "recent-half", 5, &[300; 22]);

    let performance = db.performance_summary().unwrap();
    let pred_power = performance.prediction_power.expect("prediction power");
    assert_eq!(Some(pred_power), performance.power);
    let half = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 21_097.5).abs() < 0.01)
        .expect("half marathon prediction");
    assert_eq!(half.source, "power");
    // 预测时间应围绕该跑力的 Daniels 等效半马水平，而非死板照抄原始分段。
    assert!(half.time_seconds > 6_000 && half.time_seconds < 7_200);
    let marathon = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 42_195.0).abs() < 0.01)
        .expect("marathon prediction");
    assert_eq!(marathon.source, "power");
    assert!(
        marathon.time_seconds > half.time_seconds * 2,
        "marathon {} should be slower than 2x half {}",
        marathon.time_seconds,
        half.time_seconds
    );
    assert!(performance.riegel_exponent.is_none());
}

#[test]
fn training_zones_prefer_result_power_over_heart_rate_power() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "recent-5k", 3, &[240, 239, 238, 241, 242]);

    let zones = db.training_zones().unwrap();
    assert_eq!(zones.source, "training");
    assert!(zones.power.is_some());
    assert_eq!(zones.zones.len(), 6);
}

#[test]
fn running_review_keeps_surfaces_separate_and_uses_threshold_at_period_end() {
    let db = Database::in_memory().unwrap();
    let today = Local::now().date_naive();
    let to = today - ChronoDuration::days(2);
    let from = to - ChronoDuration::days(6);
    insert_split_run(&db, "steady-road", 3, &[360; 8]);
    insert_split_run(&db, "steady-treadmill", 4, &[340; 8]);
    db.conn
        .execute_batch(
            "UPDATE workouts SET workout_type='treadmill' WHERE workout_id='steady-treadmill';
         UPDATE workouts SET max_hr=185 WHERE workout_id='steady-road';
         UPDATE workout_splits SET avg_hr=CASE WHEN split_index<=4 THEN 140 ELSE 160 END,
                elevation_gain_m=4, elevation_loss_m=4;",
        )
        .unwrap();
    for (date, metric, value) in [
        (to, "lactate_threshold_hr", 155.0),
        (today, "lactate_threshold_hr", 175.0),
        (to, "resting_hr", 55.0),
    ] {
        db.conn
            .execute(
                "INSERT INTO daily_metrics(date,metric,value,unit,source_scope)
             VALUES(?1,?2,?3,'bpm','device')",
                params![date.to_string(), metric, value],
            )
            .unwrap();
    }

    let report = db.running_review(from, to).unwrap();
    assert_eq!((report.road_runs, report.treadmill_runs), (1, 1));
    assert_eq!(report.threshold_hr, Some(155.0));
    assert_eq!(report.heart_rate_seconds, Some([0, 1440, 1440]));
    assert_eq!(report.road_stability[0].median_cv_pct, 0.0);
    assert_eq!(report.treadmill_stability[0].workouts, 1);
    assert_eq!(
        report
            .pace_zones
            .iter()
            .map(|zone| zone.seconds)
            .sum::<i64>(),
        2880
    );
    assert!(report
        .pace_zones
        .iter()
        .any(|zone| zone.measured_trimp.is_some()));
    assert_eq!(report.durability_samples, 1);
    let decoupling = report.median_decoupling_pct.unwrap();
    assert!((decoupling - 14.3).abs() < 0.1);
}

#[test]
fn excluding_a_workout_removes_it_from_power_and_technical_stats() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "fast-5k", 3, &[240, 239, 238, 241, 242]);
    db.conn
        .execute(
            "UPDATE workouts SET avg_cadence_spm = 180.0, avg_stride_cm = 110.0
             WHERE workout_id = 'fast-5k'",
            [],
        )
        .unwrap();

    assert!(db.workout_performance_included("fast-5k").unwrap());
    let before = db.performance_summary().unwrap();
    assert!(before.power.is_some());
    assert!(!before.efforts.is_empty());
    assert!(db
        .technical_stats(30)
        .unwrap()
        .zones
        .iter()
        .any(|zone| zone.cadence_spm.is_some()));

    db.set_workout_performance_included("fast-5k", false)
        .unwrap();
    assert!(!db.workout_performance_included("fast-5k").unwrap());
    let after = db.performance_summary().unwrap();
    assert!(after.power.is_none());
    assert!(after.efforts.is_empty());
    assert!(db
        .technical_stats(30)
        .unwrap()
        .zones
        .iter()
        .all(|zone| zone.cadence_spm.is_none()));

    db.set_workout_performance_included("fast-5k", true)
        .unwrap();
    assert!(db.performance_summary().unwrap().power.is_some());
}

#[test]
fn period_stats_use_calendar_week_and_fill_buckets() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    let monday_days_ago = Local::now().date_naive().weekday().num_days_from_monday() as i64;
    let previous_monday = monday_days_ago + 7;
    insert_run(&db, "week-run-1", previous_monday, true);
    insert_run(&db, "week-run-2", previous_monday - 2, true);
    insert_run(&db, "current-run", 0, true);

    let stats = db.period_stats("week", -1).unwrap();
    assert_eq!(stats.period, "week");
    assert_eq!(stats.granularity, "day");
    assert_eq!(stats.workouts, 2);
    assert!((stats.distance_meters - 7200.0).abs() < 0.1);
    assert_eq!(stats.moving_seconds, 2400);
    assert_eq!(stats.buckets.len(), 7);
    assert!(stats.has_next);
    assert!((stats.buckets[0].distance_meters - 3600.0).abs() < 0.1);
    assert!((stats.buckets[2].distance_meters - 3600.0).abs() < 0.1);
    assert!(stats.avg_hr.is_some());

    let current = db.period_stats("week", 0).unwrap();
    assert_eq!(current.workouts, 1);
    assert!(!current.has_next);
}

#[test]
fn period_stats_all_starts_at_the_earliest_run() {
    let db = Database::in_memory().unwrap();
    insert_run(&db, "old-run", 400, true);
    insert_run(&db, "recent-run", 10, true);

    let stats = db.period_stats("all", 0).unwrap();
    assert_eq!(stats.period, "all");
    assert_eq!(stats.workouts, 2);
    assert!((stats.distance_meters - 7200.0).abs() < 0.1);
    assert!(!stats.has_previous);
    assert!(!stats.has_next);
    assert!(!stats.buckets.is_empty());
    assert_eq!(
        stats.start,
        (Local::now().date_naive() - ChronoDuration::days(400)).to_string()
    );

    let year = db.period_stats("year", 0).unwrap();
    assert_eq!(year.granularity, "month");
    assert_eq!(year.buckets.len(), 12);
    assert!(year.workouts <= 2);
}

#[test]
fn sport_period_stats_use_the_selected_sport_for_history_and_totals() {
    let db = Database::in_memory().unwrap();
    insert_run(&db, "short-run", 1, true);
    let start = local_start(35);
    db.insert_workout(&Workout {
        workout_id: "older-ride".into(),
        workout_type: "ride".into(),
        normalized_type: "ride".into(),
        effective_type: "ride".into(),
        start_time: start,
        end_time: start + ChronoDuration::minutes(24),
        distance_meters: Some(8000.0),
        moving_seconds: Some(1200),
        ..Default::default()
    })
    .unwrap();

    let all = db.sport_period_stats("all", 0, "all").unwrap();
    let running = db.period_stats("all", 0).unwrap();
    let cycling = db.sport_period_stats("all", 0, "ride").unwrap();
    assert_eq!((all.workouts, all.distance_meters), (2, 11600.0));
    assert_eq!((running.workouts, running.distance_meters), (1, 3600.0));
    assert_eq!((cycling.workouts, cycling.distance_meters), (1, 8000.0));
    assert_eq!(
        (cycling.moving_seconds, cycling.avg_pace_sec_per_km),
        (1200, Some(150.0))
    );
    assert_eq!(all.start, cycling.start);
    assert!(all.start < running.start);
    assert_eq!(all.avg_pace_sec_per_km, None);
    assert_eq!(cycling.current_power, None);
}

#[test]
fn workout_months_group_runs_by_local_month() {
    let db = Database::in_memory().unwrap();
    insert_run(&db, "run-today", 0, true);
    insert_run(&db, "run-yesterday", 1, true);
    insert_run(&db, "run-old", 40, true);

    let months = db.workout_months().unwrap();
    assert_eq!(months.iter().map(|month| month.workouts).sum::<i64>(), 3);
    let distance: f64 = months.iter().map(|month| month.distance_meters).sum();
    assert!((distance - 10800.0).abs() < 0.1);
    assert!(months.windows(2).all(|pair| pair[0].month >= pair[1].month));
}

#[test]
fn technical_stats_group_cadence_and_stride_by_pace_zone() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    for (index, days_ago) in [1, 7, 14, 21].into_iter().enumerate() {
        let workout_id = format!("technique-{index}");
        insert_run(&db, &workout_id, days_ago, true);
        set_technique(&db, &workout_id, 176.0 + index as f64, 98.0 + index as f64);
    }
    db.recompute_analytics(30).unwrap();

    let stats = db.technical_stats(30).unwrap();
    assert_eq!(stats.window_days, 30);
    assert_eq!(stats.zones.len(), 6);
    assert!(stats.power.is_some());
    assert_eq!(stats.zones.iter().map(|zone| zone.workouts).sum::<i64>(), 4);
    let used: Vec<_> = stats
        .zones
        .iter()
        .filter(|zone| zone.workouts > 0)
        .collect();
    assert!(!used.is_empty());
    assert!(used
        .iter()
        .all(|zone| zone.cadence_spm.is_some() && zone.stride_cm.is_some()));
    assert!(used.iter().all(|zone| zone.ground_contact_ms.is_none()
        && zone.vertical_oscillation_mm.is_none()
        && zone.flight_time_ms.is_none()
        && zone.ground_contact_balance_left_pct.is_none()));
}

#[test]
fn technical_stats_aggregate_posture_samples_without_inventing_missing_metrics() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    for (index, days_ago) in [1, 7, 14, 21].into_iter().enumerate() {
        let workout_id = format!("posture-{index}");
        insert_run(&db, &workout_id, days_ago, true);
        set_technique(&db, &workout_id, 160.0, 95.0);
        let start = local_start(days_ago);
        let samples = (0..=600)
            .step_by(5)
            .map(|offset| crate::decoder::WorkoutSample {
                timestamp: start + ChronoDuration::seconds(offset),
                heart_rate: Some(150),
                speed: Some(3.0),
                cadence: Some(180.0),
                stride_cm: Some(110.0),
                ground_contact_ms: Some(250.0),
                vertical_oscillation_mm: Some(80.0),
                ..Default::default()
            })
            .collect();
        replace_series(&db, &workout_id, samples, Vec::new());
    }
    db.recompute_analytics(30).unwrap();

    let stats = db.technical_stats(30).unwrap();
    let zone = stats.zones.iter().find(|zone| zone.workouts > 0).unwrap();
    assert_eq!(zone.workouts, 4);
    assert_eq!(zone.cadence_spm, Some(180.0));
    assert_eq!(zone.stride_cm, Some(110.0));
    assert_eq!(zone.ground_contact_ms, Some(250.0));
    assert_eq!(zone.vertical_oscillation_mm, Some(80.0));
    assert_eq!(zone.vertical_ratio_pct, Some(7.3));
    // 步频 180 → 单步 333.3 ms，触地 250 ms → 腾空 83.3 ms。
    assert_eq!(zone.flight_time_ms, Some(83.3));
    assert_eq!(zone.contact_flight_ratio, Some(0.33));
    assert!(zone.ground_contact_balance_left_pct.is_none());
    assert!(zone.ground_contact_balance_right_pct.is_none());
}

#[test]
fn instant_power_is_anchored_to_race_performance_from_its_own_day() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    // 一场远快于日常心率水平的 5K（约 3:00/km 的合成数值）在 30 天前；
    // 日常跑分布在它前后，最近的一次攒够了 5 次的中心样本。
    let race_date = (Local::now().date_naive() - ChronoDuration::days(30)).to_string();
    let now = Utc::now().to_rfc3339();
    db.conn
        .execute(
            "INSERT INTO races
                (name, race_date, sport, distance_m, priority, result_seconds, notes,
                 created_at, updated_at)
             VALUES('Anchor 5K', ?1, 'running', 5000.0, 'a', 900, '', ?2, ?2)",
            params![race_date, now],
        )
        .unwrap();
    for (index, days_ago) in [32, 20, 16, 12, 8, 4, 2].into_iter().enumerate() {
        insert_run(&db, &format!("base-{index}"), days_ago, true);
    }
    db.recompute_analytics(40).unwrap();

    let instant = |workout_id: &str| -> f64 {
        db.conn
            .query_row(
                "SELECT instant_power FROM workout_analytics WHERE workout_id = ?1",
                [workout_id],
                |row| row.get::<_, Option<f64>>(0),
            )
            .unwrap()
            .expect("qualified run gets an instant power")
    };
    // 比赛之前的那次跑不吃到锚点（锚点只用截至当天的成绩），保持原值。
    let before_race = instant("base-0");
    // 比赛之后、中心样本攒够的那次跑被抬到成绩跑力的刻度上。
    let anchored = instant("base-6");
    assert!(
        anchored > before_race + 5.0,
        "anchored {anchored} should ride the race anchor above raw {before_race}"
    );
    assert!(
        anchored <= before_race * 2.0,
        "anchor scale stays within its clamp: {anchored} vs {before_race}"
    );
}

#[test]
fn sleep_summary_uses_circular_time_for_bedtime_and_wake_regularity() {
    let db = Database::in_memory().unwrap();
    insert_sleep_at(&db, "sleep-a", 1, 23, 50, 440);
    insert_sleep_at(&db, "sleep-b", 3, 0, 10, 440);
    insert_sleep_at(&db, "sleep-c", 5, 23, 40, 440);

    let summary = db.sleep_summary(30).unwrap();
    assert_eq!(summary.nights, 3);
    assert_eq!(summary.average_duration_minutes, Some(440.0));
    assert!(
        summary.regularity_score.unwrap() > 85.0,
        "规律分：{}",
        summary.regularity_score.unwrap()
    );
    let bedtime = summary.average_bedtime_minutes.unwrap();
    assert!(
        bedtime < 60.0 || bedtime > 1380.0,
        "跨午夜均值落在午夜附近：{bedtime}"
    );
    assert_eq!(summary.days.len(), 3);
}

#[test]
fn historical_week_queries_use_calendar_dates_for_workouts_sleep_and_recovery() {
    let db = Database::in_memory().unwrap();
    let today = Local::now().date_naive();
    let from = today - ChronoDuration::days(13);
    let to = today - ChronoDuration::days(7);
    for (id, ago) in [("older", 14), ("first", 13), ("last", 7), ("newer", 6)] {
        insert_run(&db, id, ago, false);
        insert_sleep_at(&db, id, ago, 0, 5, if id == "newer" { 600 } else { 420 });
    }
    db.recompute_analytics(30).unwrap();
    assert_eq!(db.running_metric_summary_ending(7, to).unwrap().workouts, 2);
    assert_eq!(
        db.running_metric_summary_ending(7, from.pred_opt().unwrap())
            .unwrap()
            .workouts,
        1
    );
    for (offset, expected) in [(0, "last"), (1, "first")] {
        let workouts = db.workouts_page_between(from, to, 1, offset).unwrap();
        assert_eq!(workouts[0].workout_id, expected);
    }
    let sleep = db.sleep_summary_between(from, to).unwrap();
    assert_eq!(sleep.nights, 2);
    assert_eq!(sleep.average_duration_minutes, Some(420.0));
    let recovery = db.recovery_days_between(from, to).unwrap();
    assert_eq!(recovery.len(), 7);
    assert_eq!(recovery[0].date, from.to_string());
    assert_eq!(recovery[6].date, to.to_string());
}

#[test]
fn morning_guidance_uses_wake_date_and_history_before_today() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    for (index, ago) in [1, 8, 16].into_iter().enumerate() {
        insert_run(&db, &format!("prior-run-{index}"), ago, true);
    }
    let today = Local::now().date_naive();
    db.recompute_analytics(30).unwrap();
    db.conn
        .execute(
            "UPDATE daily_metrics SET value=CASE metric WHEN 'sleep_hrv' THEN 35 ELSE 65 END
         WHERE date=?1 AND metric IN ('sleep_hrv','resting_hr')",
            [today.to_string()],
        )
        .unwrap();
    db.conn.execute(
        "UPDATE daily_performance SET fitness=900, fatigue=900, form=0,current_power=99 WHERE date=?1",
        [today.to_string()],
    ).unwrap();

    let guidance = db.morning_guidance(today).unwrap();
    assert_eq!(guidance.latest_sleep_date, Some(today));
    assert_eq!(guidance.hrv_ms.value, Some(35.0));
    assert_eq!(guidance.hrv_ms.baseline, Some(60.0));
    assert_eq!(guidance.hrv_ms.last_week_median, Some(60.0));
    assert_eq!(guidance.resting_hr.baseline, Some(55.0));
    assert_eq!(guidance.action, "ease_off");
    assert_eq!(guidance.load.unwrap().date, today.pred_opt().unwrap());
    let power = guidance.running_power.unwrap();
    assert_eq!(power.date, today.pred_opt().unwrap());
    assert_ne!(power.value, 99.0);

    db.conn
        .execute(
            "DELETE FROM sleep_sessions WHERE date(end_time,'localtime')=?1",
            [today.to_string()],
        )
        .unwrap();
    let stale = db.morning_guidance(today).unwrap();
    assert_eq!(stale.latest_sleep_date, today.pred_opt());
    assert_eq!(stale.action, "insufficient");
    assert_eq!(stale.sleep_minutes.value, None);

    insert_run(&db, "today-run", 0, true);
    assert_eq!(
        db.morning_guidance(today).unwrap().action,
        "review_completed"
    );
}

#[test]
fn lactate_threshold_returns_the_latest_hr_and_pace_readings() {
    let db = Database::in_memory().unwrap();
    for (days_ago, hr, pace) in [(2, 168.0, 300.0), (1, 171.0, 295.0)] {
        let date = (Local::now().date_naive() - ChronoDuration::days(days_ago)).to_string();
        for (metric, value, unit) in [
            ("lactate_threshold_hr", hr, "bpm"),
            ("lactate_threshold_pace", pace, "s/km"),
        ] {
            db.conn
                .execute(
                    "INSERT INTO daily_metrics(date, metric, value, unit, source_scope)
                     VALUES(?1, ?2, ?3, ?4, 'device')",
                    params![date, metric, value, unit],
                )
                .unwrap();
        }
    }

    let threshold = db.lactate_threshold().unwrap();
    assert_eq!(threshold.hr.unwrap().value, 171.0);
    assert_eq!(threshold.pace.unwrap().value, 295.0);
}

#[test]
fn missing_heart_rate_leaves_power_and_load_empty() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    insert_run(&db, "no-hr", 1, false);
    insert_run(&db, "known-load", 1, true);
    insert_run(&db, "prior-load", 3, true);

    db.recompute_analytics(30).unwrap();
    let summary = db.metric_summary(30).unwrap();
    assert!(summary.current_power.is_none());
    assert!(summary.recovery_ratio.is_some());

    let power: Option<f64> = db
        .conn
        .query_row(
            "SELECT instant_power FROM workout_analytics WHERE workout_id = 'no-hr'",
            [],
            |row| row.get(0),
        )
        .unwrap();
    assert!(power.is_none());

    let day = (Local::now().date_naive() - ChronoDuration::days(1)).to_string();
    let trimp: Option<f64> = db
        .conn
        .query_row(
            "SELECT trimp_total FROM daily_performance WHERE date = ?1",
            [&day],
            |row| row.get(0),
        )
        .unwrap();
    assert!(
        trimp.is_none(),
        "partially measured training must not look like a complete day"
    );
    let state = db.load_state(4).unwrap();
    assert_eq!(state[2].date, day);
    assert!(
        state[1].fatigue.is_some(),
        "a completed observed rest day advances the load model"
    );
    assert!(
        state[2].fatigue.is_none(),
        "missing load must not appear as recovery"
    );
}

#[test]
fn ability_profile_normalizes_zone_minutes_across_windows_and_uses_stride_duty_factor() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    let lt_date = (Local::now().date_naive() - ChronoDuration::days(2)).to_string();
    db.conn
        .execute(
            "INSERT INTO daily_metrics(date, metric, value, unit, source_scope)
             VALUES(?1, 'lactate_threshold_pace', 280.0, 's/km', 'device')",
            params![lt_date],
        )
        .unwrap();

    for (id, days_ago) in [("w1", 1), ("w2", 10), ("w3", 20)] {
        let start = local_start(days_ago);
        let end = start + ChronoDuration::seconds(1800);
        db.insert_workout(&Workout {
            workout_id: id.into(),
            workout_type: "run".into(),
            normalized_type: "run".into(),
            type_source: "string_field".into(),
            effective_type: "run".into(),
            start_time: start,
            end_time: end,
            distance_meters: Some(6_000.0),
            avg_hr: Some(158),
            max_hr: Some(190),
            moving_seconds: Some(1800),
            source_scope: SourceScope::Device,
            sample_count: 361,
            ..Default::default()
        })
        .unwrap();
        let samples = (0..=1800)
            .step_by(5)
            .map(|offset| crate::decoder::WorkoutSample {
                timestamp: start + ChronoDuration::seconds(offset),
                heart_rate: Some(158),
                speed: Some(3.333),
                altitude_m: Some(0.0),
                cadence: Some(180.0),
                stride_cm: Some(111.0),
                ground_contact_ms: Some(230.0),
                vertical_oscillation_mm: Some(90.0),
                ..Default::default()
            })
            .collect();
        replace_series(&db, id, samples, Vec::new());
    }

    db.recompute_analytics(180).unwrap();
    let profile_30 = db.ability_profile(30).unwrap();
    let profile_180 = db.ability_profile(180).unwrap();

    let dim_score = |p: &crate::analytics::RunningAbilityProfile, key: &str| {
        p.dimensions
            .iter()
            .find(|d| d.key == key)
            .and_then(|d| d.score)
            .unwrap()
    };
    let thr_30 = dim_score(&profile_30, "threshold");
    let thr_180 = dim_score(&profile_180, "threshold");
    assert!(
        (thr_30 - thr_180).abs() <= 1.0,
        "weekly zone normalization should keep identical activity threshold close across 30d ({thr_30}) vs 180d ({thr_180})"
    );

    let econ_30 = dim_score(&profile_30, "economy");
    assert!(
        econ_30 >= 75.0,
        "stride duty factor near 0.345 should contribute to a strong economy score, got {econ_30}"
    );
    let tech = db.technical_stats(30).unwrap();
    let active_zone = tech
        .zones
        .iter()
        .find(|z| z.cadence_spm.is_some())
        .expect("active technical zone");
    assert!((active_zone.cadence_spm.unwrap() - 180.0).abs() < 0.5);
    assert!((active_zone.ground_contact_ms.unwrap() - 230.0).abs() < 0.5);
    assert!(active_zone.flight_time_ms.unwrap() > 95.0);
}

#[test]
fn technical_stats_filters_walk_outliers_and_converts_pace_fallback_units() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);

    for (id, days_ago) in [("tech-good-1", 2), ("tech-good-2", 8), ("tech-good-3", 15)] {
        let start_good = local_start(days_ago);
        db.insert_workout(&Workout {
            workout_id: id.into(),
            workout_type: "run".into(),
            normalized_type: "run".into(),
            type_source: "string_field".into(),
            effective_type: "run".into(),
            start_time: start_good,
            end_time: start_good + ChronoDuration::seconds(1200),
            distance_meters: Some(4000.0),
            avg_hr: Some(155),
            max_hr: Some(190),
            moving_seconds: Some(1200),
            source_scope: SourceScope::Device,
            sample_count: 241,
            ..Default::default()
        })
        .unwrap();
        let good_samples = (0..=1200)
            .step_by(5)
            .map(|offset| crate::decoder::WorkoutSample {
                timestamp: start_good + ChronoDuration::seconds(offset),
                heart_rate: Some(155),
                pace: Some(0.30),
                altitude_m: Some(0.0),
                cadence: Some(180.0),
                stride_cm: Some(112.0),
                ground_contact_ms: Some(240.0),
                vertical_oscillation_mm: Some(90.0),
                ..Default::default()
            })
            .collect();
        replace_series(&db, id, good_samples, Vec::new());
    }

    let start_outlier = local_start(1);
    db.insert_workout(&Workout {
        workout_id: "tech-outlier".into(),
        workout_type: "run".into(),
        normalized_type: "run".into(),
        type_source: "string_field".into(),
        effective_type: "run".into(),
        start_time: start_outlier,
        end_time: start_outlier + ChronoDuration::seconds(1200),
        distance_meters: Some(4000.0),
        avg_hr: Some(140),
        max_hr: Some(190),
        avg_cadence_spm: Some(85.0),
        avg_stride_cm: Some(30.0),
        moving_seconds: Some(1200),
        source_scope: SourceScope::Device,
        sample_count: 241,
        ..Default::default()
    })
    .unwrap();
    let outlier_samples = (0..=1200)
        .step_by(5)
        .map(|offset| crate::decoder::WorkoutSample {
            timestamp: start_outlier + ChronoDuration::seconds(offset),
            heart_rate: Some(140),
            speed: Some(3.333),
            cadence: Some(85.0),
            stride_cm: Some(30.0),
            ground_contact_ms: Some(600.0),
            vertical_oscillation_mm: Some(220.0),
            vertical_ratio_pct: Some(35.0),
            ..Default::default()
        })
        .collect();
    replace_series(&db, "tech-outlier", outlier_samples, Vec::new());

    db.recompute_analytics(30).unwrap();
    let stats = db.technical_stats(30).unwrap();
    let active = stats
        .zones
        .iter()
        .find(|z| z.cadence_spm.is_some())
        .expect("pace fallback * 1000 should land in a pace zone");
    assert!((active.cadence_spm.unwrap() - 180.0).abs() < 1.0);
    assert!((active.stride_cm.unwrap() - 112.0).abs() < 1.0);
    assert!((active.ground_contact_ms.unwrap() - 240.0).abs() < 1.0);
    assert!((active.vertical_oscillation_mm.unwrap() - 90.0).abs() < 1.0);
    assert!(active.flight_time_ms.unwrap() > 80.0);
}

#[test]
fn recompute_uses_rolling_rhr_and_decays_unobserved_gap_days() {
    let db = Database::in_memory().unwrap();
    let today = Local::now().date_naive();
    for days_ago in 20..=30 {
        let date = (today - ChronoDuration::days(days_ago)).to_string();
        db.conn
            .execute(
                "INSERT INTO daily_metrics(date, metric, value, unit, source_scope)
                 VALUES(?1, 'resting_hr', 50.0, 'bpm', 'device')",
                params![date],
            )
            .unwrap();
    }
    for days_ago in 1..=10 {
        let date = (today - ChronoDuration::days(days_ago)).to_string();
        db.conn
            .execute(
                "INSERT INTO daily_metrics(date, metric, value, unit, source_scope)
                 VALUES(?1, 'resting_hr', 62.0, 'bpm', 'device')",
                params![date],
            )
            .unwrap();
    }
    insert_run(&db, "early-run", 22, true);
    insert_run(&db, "recent-run", 2, true);

    db.recompute_analytics(40).unwrap();

    let (trimp_early, trimp_recent): (f64, f64) = (
        db.conn
            .query_row(
                "SELECT trimp FROM workout_analytics WHERE workout_id = 'early-run'",
                [],
                |row| row.get(0),
            )
            .unwrap(),
        db.conn
            .query_row(
                "SELECT trimp FROM workout_analytics WHERE workout_id = 'recent-run'",
                [],
                |row| row.get(0),
            )
            .unwrap(),
    );
    assert!(
        trimp_early > trimp_recent + 1.0,
        "historical run at lower rolling RHR ({trimp_early}) should have higher TRIMP than identical HR run at higher rolling RHR ({trimp_recent})"
    );

    let gap_day = (today - ChronoDuration::days(15)).to_string();
    let run_day = (today - ChronoDuration::days(22)).to_string();
    let (fit_run, fit_gap, trimp_gap, form_gap): (f64, f64, Option<f64>, Option<f64>) = (
        db.conn
            .query_row(
                "SELECT fitness FROM daily_performance WHERE date = ?1",
                [&run_day],
                |row| row.get(0),
            )
            .unwrap(),
        db.conn
            .query_row(
                "SELECT fitness FROM daily_performance WHERE date = ?1",
                [&gap_day],
                |row| row.get(0),
            )
            .unwrap(),
        db.conn
            .query_row(
                "SELECT trimp_total FROM daily_performance WHERE date = ?1",
                [&gap_day],
                |row| row.get(0),
            )
            .unwrap(),
        db.conn
            .query_row(
                "SELECT form FROM daily_performance WHERE date = ?1",
                [&gap_day],
                |row| row.get(0),
            )
            .unwrap(),
    );
    assert!(trimp_gap.is_none());
    assert!(form_gap.is_none());
    assert!(
        fit_gap < fit_run,
        "unobserved historical gap day ({fit_gap}) must decay CTL compared to prior run day ({fit_run})"
    );
}

#[test]
fn performance_summary_uses_actual_longest_run_including_trail() {
    let seed_with_trail = |include_trail: bool| {
        let db = Database::in_memory().unwrap();
        seed_daily_context(&db);
        let start_road = local_start(10);
        db.insert_workout(&Workout {
            workout_id: "road-10k".into(),
            workout_type: "run".into(),
            normalized_type: "run".into(),
            type_source: "string_field".into(),
            effective_type: "run".into(),
            start_time: start_road,
            end_time: start_road + ChronoDuration::seconds(3000),
            distance_meters: Some(10_000.0),
            avg_hr: Some(165),
            max_hr: Some(190),
            moving_seconds: Some(3000),
            source_scope: SourceScope::Device,
            sample_count: 601,
            ..Default::default()
        })
        .unwrap();
        let road_samples = (0..=3000)
            .step_by(5)
            .map(|offset| crate::decoder::WorkoutSample {
                timestamp: start_road + ChronoDuration::seconds(offset),
                heart_rate: Some(165),
                speed: Some(3.333),
                altitude_m: Some(0.0),
                ..Default::default()
            })
            .collect();
        replace_series(&db, "road-10k", road_samples, Vec::new());

        if include_trail {
            let start_trail = local_start(5);
            db.insert_workout(&Workout {
                workout_id: "trail-28k".into(),
                workout_type: "trail_running".into(),
                normalized_type: "trail_running".into(),
                type_source: "string_field".into(),
                effective_type: "trail_running".into(),
                start_time: start_trail,
                end_time: start_trail + ChronoDuration::seconds(10_800),
                distance_meters: Some(28_000.0),
                avg_hr: Some(148),
                max_hr: Some(190),
                moving_seconds: Some(10_800),
                source_scope: SourceScope::Device,
                sample_count: 0,
                ..Default::default()
            })
            .unwrap();
        }
        db.recompute_analytics(180).unwrap();
        let summary = db.performance_summary().unwrap();
        summary
            .predictions
            .into_iter()
            .find(|p| (p.distance_m - 42_195.0).abs() < 1.0)
            .unwrap()
            .time_seconds
    };

    let only_10k_marathon = seed_with_trail(false);
    let with_trail_marathon = seed_with_trail(true);
    assert!(
        with_trail_marathon < only_10k_marathon,
        "including 28km trail long run ({with_trail_marathon}s) should reduce marathon penalty vs 10km longest ({only_10k_marathon}s)"
    );
}
