//! VACUUM 的阈值、退避和后台 worker 的行为。

use super::*;
use crate::storage::write_lock::WritePurpose;

fn temp_dir(label: &str) -> PathBuf {
    let dir =
        std::env::temp_dir().join(format!("zeppbridge-vacuum-{label}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir
}

fn open_in(dir: &Path) -> Database {
    Database::open_migrated(&dir.join("zepp.db")).unwrap()
}

#[test]
fn a_library_with_nothing_scheduled_is_left_alone() {
    let dir = temp_dir("idle");
    let db = open_in(&dir);
    db.clear_storage_vacuum_pending().unwrap();

    let outcome = db
        .vacuum_storage_with(&dir, u64::MAX, Utc::now(), false)
        .unwrap();
    assert_eq!(outcome, StorageVacuumOutcome::NothingPending);
}

#[test]
fn too_little_free_space_keeps_the_request_without_starting_a_retry_clock() {
    let dir = temp_dir("space");
    let db = open_in(&dir);
    db.mark_storage_vacuum_pending().unwrap();
    let required = db.storage_vacuum_required_free().unwrap();

    let outcome = db
        .vacuum_storage_with(&dir, required.saturating_sub(1), Utc::now(), false)
        .unwrap();
    match outcome {
        StorageVacuumOutcome::NotEnoughSpace {
            required: asked,
            free,
        } => {
            assert_eq!(asked, required);
            assert!(free < required);
        }
        other => panic!("应当因为空间不足跳过: {other:?}"),
    }
    assert!(db.storage_vacuum_pending().unwrap(), "标记必须留着");
    assert!(
        db.storage_vacuum_retry_at().unwrap().is_none(),
        "没尝试过就不该占用退避时间"
    );
}

#[test]
fn failed_attempts_back_off_one_hour_six_hours_a_day_then_weekly() {
    let dir = temp_dir("backoff");
    let db = open_in(&dir);
    db.mark_storage_vacuum_pending().unwrap();
    let now = Utc::now();
    for (attempt, hours) in [
        (1, 1),
        (2, 6),
        (3, 24),
        (4, 48),
        (5, 96),
        (6, 168),
        (20, 168),
    ] {
        let retry_at = db.note_storage_vacuum_failure(now).unwrap();
        assert_eq!(
            (retry_at - now).num_hours(),
            hours,
            "第 {attempt} 次失败后的等待时间不对"
        );
    }
}

#[test]
fn the_retry_clock_holds_the_background_round_back_but_not_a_manual_one() {
    let dir = temp_dir("retry");
    let db = open_in(&dir);
    let now = Utc::now();
    db.mark_storage_vacuum_pending().unwrap();
    let retry_at = db.note_storage_vacuum_failure(now).unwrap();

    let waiting = db
        .vacuum_storage_with(&dir, u64::MAX, now + Duration::minutes(30), false)
        .unwrap();
    assert_eq!(
        waiting,
        StorageVacuumOutcome::WaitingForRetry { retry_at },
        "退避没到点时后台这一轮应当让路"
    );

    // 手动触发（`maintenance --vacuum`）不看退避：用户现在就要做。
    let forced = db
        .vacuum_storage_with(&dir, u64::MAX, now + Duration::minutes(30), true)
        .unwrap();
    assert!(matches!(forced, StorageVacuumOutcome::Vacuumed { .. }));
    assert!(!db.storage_vacuum_pending().unwrap(), "成功后标记必须清掉");
    assert!(
        db.storage_vacuum_retry_at().unwrap().is_none(),
        "成功一次之后退避也要一起清掉，否则下次删除不会立刻整理"
    );
}

#[test]
fn vacuuming_after_a_bulk_delete_shrinks_the_file_and_clears_the_marker() {
    let dir = temp_dir("shrink");
    let db = open_in(&dir);
    db.conn
        .execute_batch(
            "CREATE TABLE scratch (payload BLOB);
             INSERT INTO scratch
                 SELECT randomblob(4096)
                 FROM (WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 300)
                       SELECT i FROM n);
             DELETE FROM scratch;
             DROP TABLE scratch;",
        )
        .unwrap();
    db.mark_storage_vacuum_pending().unwrap();
    let before = db.storage_vacuum_required_free().unwrap();

    let outcome = {
        // 其他测试可能正在并行重放 / 压缩（两个标记都是进程级的），这时 VACUUM
        // 会如实返回 Busy。等它们收手再断言真正的整理结果。
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(10);
        loop {
            let outcome = db
                .vacuum_storage_with(&dir, u64::MAX, Utc::now(), false)
                .unwrap();
            if outcome == StorageVacuumOutcome::Busy
                && (replay_in_progress() || compaction_in_progress())
                && std::time::Instant::now() < deadline
            {
                std::thread::sleep(std::time::Duration::from_millis(20));
                continue;
            }
            break outcome;
        }
    };
    match outcome {
        StorageVacuumOutcome::Vacuumed {
            before_bytes,
            after_bytes,
        } => assert!(after_bytes < before_bytes, "{before_bytes} → {after_bytes}"),
        other => panic!("应当完成 VACUUM: {other:?}"),
    }
    assert!(!db.storage_vacuum_pending().unwrap());
    assert!(db.storage_vacuum_required_free().unwrap() < before);
}

#[test]
fn another_writer_blocks_vacuum_without_consuming_a_retry() {
    let dir = temp_dir("busy");
    let db = open_in(&dir);
    db.mark_storage_vacuum_pending().unwrap();
    let guard = write_lock::try_acquire(&dir, WritePurpose::Sync).unwrap();

    let outcome = db
        .vacuum_storage_with(&dir, u64::MAX, Utc::now(), true)
        .unwrap();
    assert_eq!(outcome, StorageVacuumOutcome::Busy);
    assert!(db.storage_vacuum_pending().unwrap(), "标记必须留着");
    assert!(
        db.storage_vacuum_retry_at().unwrap().is_none(),
        "只是没轮到，不该算一次失败"
    );

    drop(guard);
    let after = db
        .vacuum_storage_with(&dir, u64::MAX, Utc::now(), false)
        .unwrap();
    assert!(matches!(after, StorageVacuumOutcome::Vacuumed { .. }));
}

#[test]
fn cleanup_schedules_vacuum_only_when_rows_actually_went_away() {
    let dir = temp_dir("cleanup");
    let db = open_in(&dir);
    db.clear_storage_vacuum_pending().unwrap();

    db.cleanup_old_data(365).unwrap();
    assert!(
        !db.storage_vacuum_pending().unwrap(),
        "什么都没删就不该安排整库重写"
    );

    db.conn
        .execute(
            "INSERT INTO raw_records
                (stream, source_key, source_scope, device_id, start_utc, end_utc,
                 payload, payload_hash, fetched_at)
             VALUES ('wellness', 'old:1', 'device', NULL, ?1, ?1, '{}', 'hash', ?1)",
            params![(Utc::now() - Duration::days(800)).to_rfc3339()],
        )
        .unwrap();
    db.cleanup_old_data(365).unwrap();
    assert!(
        db.storage_vacuum_pending().unwrap(),
        "删过行之后要安排一次 VACUUM，否则磁盘上的文件不会变小"
    );
}
