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
    let start = local_start(days_ago);
    let end = start + ChronoDuration::seconds(600);
    db.insert_workout(&Workout {
        workout_id: workout_id.into(),
        workout_type: "run".into(),
        normalized_type: "run".into(),
        type_source: "string_field".into(),
        effective_type: "run".into(),
        start_time: start,
        end_time: end,
        distance_meters: Some(1800.0),
        avg_hr: with_hr.then_some(150),
        max_hr: with_hr.then_some(190),
        moving_seconds: Some(600),
        source_scope: SourceScope::Device,
        sample_count: 121,
        ..Default::default()
    })
    .unwrap();

    let samples = (0..=600)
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
    assert!((summary.distance_meters - 7200.0).abs() < 0.1);
    assert!(
        summary.current_power.is_some(),
        "four stable runs over 21 days"
    );
    assert!(summary.training_load.is_some());
    assert_eq!(summary.recovery_ratio, Some(100.0));
    assert!((summary.avg_pace_sec_per_km.unwrap() - 333.3).abs() < 1.0);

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
    assert!(load_state.last().unwrap().fitness.is_some());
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
    assert_eq!(performance.confidence, "high");
    assert!(performance.riegel_exponent.is_some());
    assert_eq!(performance.predictions.len(), 4);
    assert!(performance
        .predictions
        .iter()
        .all(
            |prediction| prediction.low_seconds <= prediction.time_seconds
                && prediction.time_seconds <= prediction.high_seconds
        ));
    assert!(performance.previous_power.is_none());

    let trend = db.metric_trend("performance_power", 30).unwrap();
    assert!(!trend.is_empty());
}

#[test]
fn performance_predictions_use_a_recent_race_result() {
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

    let performance = db.performance_summary().unwrap();
    assert_eq!(performance.efforts.len(), 1);
    assert_eq!(performance.efforts[0].method, "race");
    let ten_k = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 10000.0).abs() < 0.01)
        .expect("10K prediction");
    assert_eq!(ten_k.time_seconds, 2700);
    assert_eq!(ten_k.source, "race");
    assert_eq!(ten_k.confidence, "high");
    assert!(ten_k.low_seconds < ten_k.time_seconds);
    assert!(ten_k.high_seconds > ten_k.time_seconds);
    assert_eq!(performance.confidence, "high");
}

#[test]
fn performance_predictions_keep_long_distances_conservative() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "recent-half", 5, &[300; 22]);

    let performance = db.performance_summary().unwrap();
    let half = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 21_097.5).abs() < 0.01)
        .expect("half marathon prediction");
    assert_eq!(half.source, "recent");
    assert!((half.time_seconds - 6_329).abs() <= 2);
    let marathon = performance
        .predictions
        .iter()
        .find(|prediction| (prediction.distance_m - 42_195.0).abs() < 0.01)
        .expect("marathon prediction");
    assert_eq!(marathon.source, "model");
    assert!(
        marathon.time_seconds > half.time_seconds * 2,
        "marathon {} should be slower than 2x half {}",
        marathon.time_seconds,
        half.time_seconds
    );
    assert!(performance.riegel_exponent.is_some());
}

#[test]
fn training_zones_prefer_result_power_over_heart_rate_power() {
    let db = Database::in_memory().unwrap();
    insert_split_run(&db, "recent-5k", 3, &[240, 239, 238, 241, 242]);

    let zones = db.training_zones().unwrap();
    assert_eq!(zones.source, "race");
    assert!(zones.power.is_some());
    assert_eq!(zones.zones.len(), 6);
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
    assert!((stats.distance_meters - 3600.0).abs() < 0.1);
    assert_eq!(stats.moving_seconds, 1200);
    assert_eq!(stats.buckets.len(), 7);
    assert!(stats.has_next);
    assert!((stats.buckets[0].distance_meters - 1800.0).abs() < 0.1);
    assert!((stats.buckets[2].distance_meters - 1800.0).abs() < 0.1);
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
    assert!((stats.distance_meters - 3600.0).abs() < 0.1);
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
fn workout_months_group_runs_by_local_month() {
    let db = Database::in_memory().unwrap();
    insert_run(&db, "run-today", 0, true);
    insert_run(&db, "run-yesterday", 1, true);
    insert_run(&db, "run-old", 40, true);

    let months = db.workout_months().unwrap();
    assert_eq!(months.iter().map(|month| month.workouts).sum::<i64>(), 3);
    let distance: f64 = months.iter().map(|month| month.distance_meters).sum();
    assert!((distance - 5400.0).abs() < 0.1);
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
}

#[test]
fn missing_heart_rate_leaves_power_and_load_empty() {
    let db = Database::in_memory().unwrap();
    seed_daily_context(&db);
    insert_run(&db, "no-hr", 1, false);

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
            [day],
            |row| row.get(0),
        )
        .unwrap();
    assert!(
        trimp.is_none(),
        "a workout without HR has no load for that day"
    );
}
