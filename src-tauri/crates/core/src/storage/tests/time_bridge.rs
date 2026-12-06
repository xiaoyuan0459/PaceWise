use super::*;
use crate::ai_tasks::{AiTask, AiTaskCategory, AiTaskCategoryRange, AiTaskDetailLevel};
use crate::storage::training_plan::{DraftOrigin, Prepared, PublishRequest, SendOutcome};
use crate::training_plan::{PlanDocument, Sport};

fn day(s: &str) -> NaiveDate {
    NaiveDate::parse_from_str(s, "%Y-%m-%d").unwrap()
}
fn document() -> PlanDocument {
    serde_json::from_value(serde_json::json!({"from":"2026-10-02","to":"2026-10-08","workouts":[{"date":"2026-10-03","sport":"running","name":"Run","focus":"Base","description":"Easy","steps":[{"kind":"active","duration":"30min","target":"hr 120-140"}]}]})).unwrap()
}
fn sent(db: &Database) -> i64 {
    let id = db.save_plan_draft(DraftOrigin::User, &document()).unwrap();
    let Prepared::Send { batch_id, sends } = db
        .prepare_plan_publish(&PublishRequest::Draft { id }, day("2026-10-02"), false)
        .unwrap()
    else {
        panic!()
    };
    for send in sends {
        db.finish_plan_publish(send.publish_id, &SendOutcome::Delivered)
            .unwrap();
    }
    batch_id
}
#[test]
fn strips_distinguish_record_presence_missing_value_and_incomplete_daily_duration() {
    let db = Database::in_memory().unwrap();
    db.insert_daily_metric(&DailyMetric {
        date: "2026-10-02".into(),
        metric: "physical_readiness".into(),
        value: 80.0,
        unit: "score".into(),
        source_scope: SourceScope::Device,
        device_id: None,
    })
    .unwrap();
    let mut w = workout_with_type(None, "running", "verified");
    w.start_time = Local
        .with_ymd_and_hms(2026, 10, 3, 7, 0, 0)
        .unwrap()
        .with_timezone(&Utc);
    w.end_time = w.start_time + Duration::minutes(30);
    w.moving_seconds = Some(1800);
    db.insert_workout(&w).unwrap();
    w.workout_id = "second".into();
    w.moving_seconds = None;
    db.insert_workout(&w).unwrap();
    let rows = db.ai_task_day_strip(3, day("2026-10-03")).unwrap();
    let recovery = rows
        .iter()
        .find(|r| r.category == AiTaskCategory::Recovery)
        .unwrap();
    assert!(!recovery.cells[0].has);
    assert_eq!(recovery.cells[0].value, None);
    assert!(recovery.cells[1].has);
    assert_eq!(recovery.cells[1].value, None);
    let workouts = rows
        .iter()
        .find(|r| r.category == AiTaskCategory::Workout)
        .unwrap();
    assert!(workouts.cells[2].has);
    assert_eq!(workouts.cells[2].value, None);
    assert_eq!(workouts.cells[2].workout_ids.len(), 2);
}
#[test]
fn adherence_uses_only_delivered_non_undone_day_and_sport_snapshots() {
    let db = Database::in_memory().unwrap();
    let id = sent(&db);
    let mut w = workout_with_type(None, "cycling", "verified");
    w.workout_id = "ride".into();
    w.start_time = Local
        .with_ymd_and_hms(2026, 10, 3, 7, 0, 0)
        .unwrap()
        .with_timezone(&Utc);
    w.end_time = w.start_time + Duration::minutes(30);
    db.insert_workout(&w).unwrap();
    let comparison = db
        .plan_adherence(day("2026-10-03"), day("2026-10-03"))
        .unwrap();
    assert_eq!(comparison[0].verdict, "missed");
    assert!(!comparison[0].actual[0].compatible);
    w.workout_id = "run".into();
    w.workout_type = "outdoor_running".into();
    w.normalized_type = w.workout_type.clone();
    db.insert_workout(&w).unwrap();
    assert_eq!(
        db.plan_adherence(day("2026-10-03"), day("2026-10-03"))
            .unwrap()[0]
            .verdict,
        "done"
    );
    db.conn
        .execute(
            "UPDATE training_plan_publishes SET state='unknown' WHERE id=?1",
            [id],
        )
        .unwrap();
    assert!(db
        .plan_adherence(day("2026-10-03"), day("2026-10-03"))
        .unwrap()[0]
        .planned
        .is_none());
    db.conn
        .execute(
            "UPDATE training_plan_publishes SET state='sent',undone=1 WHERE id=?1",
            [id],
        )
        .unwrap();
    assert!(db
        .plan_adherence(day("2026-10-03"), day("2026-10-03"))
        .unwrap()[0]
        .planned
        .is_none());
    assert!(crate::storage::plan_adherence::compatible_sport(
        Sport::Running,
        "trail_running"
    ));
    assert!(!crate::storage::plan_adherence::compatible_sport(
        Sport::PoolSwim,
        "open_water_swim"
    ));
}
#[test]
fn exchanges_link_the_pasted_draft_and_persist_profile_independently() {
    let db = Database::in_memory().unwrap();
    db.set_ai_profile_note("Local context").unwrap();
    let task = AiTask {
        schema_version: 1,
        id: "task".into(),
        title: "Title".into(),
        template_id: None,
        workout_ids: vec![],
        categories: vec![AiTaskCategoryRange {
            category: AiTaskCategory::Sleep,
            enabled: true,
            days_before: 13,
            include_workout_day: true,
            excluded_metrics: vec![],
            picked_days: vec![],
        }],
        detail_level: AiTaskDetailLevel::Standard,
        prompt: "Question".into(),
        personal_note: "Local context".into(),
        attachments: vec![],
        include_precise_gps: false,
        mcp_shared: false,
        created_at: "".into(),
        updated_at: "".into(),
    };
    db.record_ai_exchange(&task, "chatgpt", "demo.md").unwrap();
    let id = db
        .save_plan_draft(DraftOrigin::AiPaste, &document())
        .unwrap();
    let exchanges = db.ai_exchange_list(10).unwrap();
    assert_eq!(exchanges[0].plan_draft_id.as_deref(), Some(id.as_str()));
    assert_eq!(exchanges[0].days_before, 13);
    assert_eq!(exchanges[0].document.as_ref(), Some(&document()));
    assert!(db.update_plan_draft(&id, &document()).unwrap());
    db.discard_plan_draft(&id).unwrap();
    assert!(!db.update_plan_draft(&id, &document()).unwrap());
    assert_eq!(db.user_prefs().unwrap().ai_profile_note, "Local context");
}

#[test]
fn exchange_rename_and_delete_touch_only_that_row() {
    let db = Database::in_memory().unwrap();
    let id = db.save_plan_draft(DraftOrigin::Mcp, &document()).unwrap();
    let other = db.save_plan_draft(DraftOrigin::Mcp, &document()).unwrap();
    let rows = db.ai_exchange_list(10).unwrap();
    assert_eq!(rows.len(), 2);
    let target = rows
        .iter()
        .find(|r| r.plan_draft_id.as_deref() == Some(id.as_str()))
        .unwrap()
        .id
        .clone();
    assert!(db
        .rename_ai_exchange(&target, "  Long run block  ")
        .unwrap());
    // 不存在的那条：不凭空记一个名字。
    assert!(!db.rename_ai_exchange("missing", "x").unwrap());
    let rows = db.ai_exchange_list(10).unwrap();
    let named = rows.iter().find(|r| r.id == target).unwrap();
    assert_eq!(named.title.as_deref(), Some("Long run block"));
    assert!(rows
        .iter()
        .filter(|r| r.id != target)
        .all(|r| r.title.is_none()));
    // 空白名字 = 回到当时的问题。
    assert!(db.rename_ai_exchange(&target, "   ").unwrap());
    assert!(db
        .ai_exchange_list(10)
        .unwrap()
        .iter()
        .all(|r| r.title.is_none()));
    assert!(db.delete_ai_exchange(&target).unwrap());
    assert!(!db.delete_ai_exchange(&target).unwrap());
    let rows = db.ai_exchange_list(10).unwrap();
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].plan_draft_id.as_deref(), Some(other.as_str()));
}

#[test]
fn workout_quality_and_plan_review_use_delivered_plan_and_real_workout() {
    let db = Database::in_memory().unwrap();
    sent(&db);
    let mut workout = workout_with_type(None, "running", "verified");
    workout.workout_id = "run".into();
    workout.start_time = Local
        .with_ymd_and_hms(2026, 10, 3, 7, 0, 0)
        .unwrap()
        .with_timezone(&Utc);
    workout.end_time = workout.start_time + Duration::minutes(27);
    workout.moving_seconds = Some(27 * 60);
    workout.distance_meters = Some(5_000.0);
    workout.avg_hr = Some(130);
    workout.training_load = Some(80.0);
    db.insert_workout(&workout).unwrap();

    db.conn
        .execute_batch(
            "INSERT INTO workout_analytics(workout_id, analysis_rev, computed_at)
         VALUES('run', 'test', '2026-10-03');
         INSERT INTO daily_performance(date, analysis_rev, computed_at)
         VALUES('2026-10-03', 'test', '2026-10-03');",
        )
        .unwrap();
    let quality = db.workout_quality("run").unwrap().expect("quality");
    assert_eq!(quality.recovery_score, None);
    assert!((quality.completion.unwrap() - 0.9).abs() < 1e-9);
    assert_eq!(quality.completion_basis, Some("duration"));
    assert_eq!(quality.planned_name.as_deref(), Some("Run"));
    assert!(quality.quality.score.unwrap() >= 90);

    let review = db
        .plan_review(day("2026-10-03"), day("2026-10-03"))
        .unwrap();
    assert_eq!(review.planned_days, 1);
    assert_eq!(review.completed_days, 1);
    assert_eq!(review.missed_days, 0);
    assert_eq!(review.completion_rate, Some(100.0));
    assert!(review.score.unwrap() >= 90);
    assert_eq!(review.days[0].verdict, "done");
    assert!(review.days[0].quality_score.is_some());
}

#[test]
fn plan_review_compares_duration_and_distance_as_per_session_ratios() {
    let db = Database::in_memory().unwrap();
    let mut plan = serde_json::to_value(document()).unwrap();
    plan["workouts"]
        .as_array_mut()
        .unwrap()
        .push(serde_json::json!({
            "date": "2026-10-04", "sport": "running", "name": "Distance run",
            "focus": "Base", "description": "Easy",
            "steps": [{"kind": "active", "duration": "5km", "target": "pace 5:00-5:30"}]
        }));
    let id = db
        .save_plan_draft(DraftOrigin::User, &serde_json::from_value(plan).unwrap())
        .unwrap();
    let Prepared::Send { sends, .. } = db
        .prepare_plan_publish(&PublishRequest::Draft { id }, day("2026-10-02"), false)
        .unwrap()
    else {
        panic!("expected a plan to publish");
    };
    for send in sends {
        db.finish_plan_publish(send.publish_id, &SendOutcome::Delivered)
            .unwrap();
    }

    for (id, day_of_month, minutes, meters) in [("short", 3, 5, 1_000.0), ("full", 4, 26, 5_000.0)]
    {
        let mut workout = workout_with_type(None, "running", "verified");
        workout.workout_id = id.into();
        workout.start_time = Local
            .with_ymd_and_hms(2026, 10, day_of_month, 7, 0, 0)
            .unwrap()
            .with_timezone(&Utc);
        workout.end_time = workout.start_time + Duration::minutes(minutes);
        workout.moving_seconds = Some(minutes * 60);
        workout.distance_meters = Some(meters);
        db.insert_workout(&workout).unwrap();
    }
    let review = db
        .plan_review(day("2026-10-03"), day("2026-10-04"))
        .unwrap();
    assert_eq!(review.completed_days, 1);
    assert_eq!(review.partial_days, 1);
    assert_eq!(review.missed_days, 0);
    assert_eq!(review.completion_rate, Some(50.0));
    assert!((review.volume_completion.unwrap() - 58.333_333).abs() < 0.001);
}

#[test]
fn tempo_quality_ignores_warmup_and_cooldown_splits() {
    let db = Database::in_memory().unwrap();
    let document: PlanDocument = serde_json::from_value(serde_json::json!({
        "from": "2026-10-02",
        "to": "2026-10-08",
        "workouts": [{
            "date": "2026-10-03",
            "sport": "running",
            "name": "Tempo",
            "focus": "Threshold",
            "description": "Warm up, steady main set, cool down",
            "steps": [
                {"kind": "warmup", "duration": "10min"},
                {"kind": "active", "duration": "20min"},
                {"kind": "cooldown", "duration": "5min"}
            ]
        }]
    }))
    .unwrap();
    let draft = db.save_plan_draft(DraftOrigin::User, &document).unwrap();
    let Prepared::Send { sends, .. } = db
        .prepare_plan_publish(
            &PublishRequest::Draft { id: draft },
            day("2026-10-02"),
            false,
        )
        .unwrap()
    else {
        panic!("plan should be publishable");
    };
    for send in sends {
        db.finish_plan_publish(send.publish_id, &SendOutcome::Delivered)
            .unwrap();
    }

    let mut workout = workout_with_type(None, "running", "verified");
    workout.workout_id = "tempo".into();
    workout.start_time = Local
        .with_ymd_and_hms(2026, 10, 3, 7, 0, 0)
        .unwrap()
        .with_timezone(&Utc);
    workout.end_time = workout.start_time + Duration::minutes(35);
    workout.moving_seconds = Some(35 * 60);
    workout.distance_meters = Some(7_000.0);
    workout.avg_hr = Some(145);
    db.insert_workout(&workout).unwrap();
    for (index, pace) in [360.0, 330.0, 300.0, 300.0, 300.0, 300.0, 360.0]
        .into_iter()
        .enumerate()
    {
        db.conn
            .execute(
                "INSERT INTO workout_splits
                    (workout_id,split_index,start_time,end_time,distance_m,duration_seconds,pace_min_per_km,partial)
                 VALUES(?1,?2,'2026-10-03T07:00:00+00:00','2026-10-03T07:05:00+00:00',1000,300,?3,0)",
                params!["tempo", index as i32 + 1, pace / 60.0],
            )
            .unwrap();
    }

    let quality = db.workout_quality("tempo").unwrap().unwrap();
    assert_eq!(quality.pace_cv_basis, "main_set");
    assert_eq!(quality.main_set_splits, 4);
    assert_eq!(quality.pace_cv, Some(0.0));
    assert_eq!(
        quality
            .split_segments
            .iter()
            .map(|segment| segment.segment)
            .collect::<Vec<_>>(),
        vec!["warmup", "warmup", "main", "main", "main", "main", "cooldown"]
    );
    assert!(quality.quality.score.unwrap() >= 95);
}

#[test]
fn plan_review_reports_missed_delivered_sessions_without_inventing_quality() {
    let db = Database::in_memory().unwrap();
    sent(&db);
    let review = db
        .plan_review(day("2026-10-03"), day("2026-10-03"))
        .unwrap();
    assert_eq!(review.planned_days, 1);
    assert_eq!(review.completed_days, 0);
    assert_eq!(review.missed_days, 1);
    assert_eq!(review.completion_rate, Some(0.0));
    assert_eq!(review.score, Some(0));
    assert_eq!(review.average_quality, None);
    assert!(review.insights.contains(&"adherence_low"));
}

#[test]
fn mcp_incoming_draft_has_a_local_history_entry_without_invented_export_scope() {
    let db = Database::in_memory().unwrap();
    db.save_plan_draft(DraftOrigin::AiPaste, &document())
        .unwrap();
    assert!(db.ai_exchange_list(10).unwrap().is_empty());
    let id = db.save_plan_draft(DraftOrigin::Mcp, &document()).unwrap();
    let rows = db.ai_exchange_list(10).unwrap();
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].provider, "mcp");
    assert_eq!(rows[0].plan_draft_id.as_deref(), Some(id.as_str()));
    assert_eq!(rows[0].categories, serde_json::json!([]));
    assert!(rows[0].md_path.is_empty());
}
