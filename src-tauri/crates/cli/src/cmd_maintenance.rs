//! `maintenance` 子命令：手动做一次整库整理（目前只有 VACUUM）。
//!
//! 桌面应用在后台按阈值和退避自己跑；这里是无头环境显式触发一次，
//! 比如刚删过大量旧数据、或者换机器前想把文件缩到最小。

use super::*;
use zeppbridge_core::storage::StorageVacuumOutcome;

pub(super) fn cmd_maintenance(args: &[String]) -> u8 {
    let json_mode = scan_json_flag(args);
    let flags = match Flags::parse(args) {
        Ok(flags) => flags,
        Err(message) => return fail(json_mode, EXIT_USAGE, "usage", &message),
    };
    if let Err(message) = flags.reject_unknown(&["json", "vacuum"]) {
        return fail(json_mode, EXIT_USAGE, "usage", &message);
    }
    if let Err(message) = flags.reject_duplicates() {
        return fail(json_mode, EXIT_USAGE, "usage", &message);
    }
    if !flags.has("vacuum") {
        return fail(
            json_mode,
            EXIT_USAGE,
            "usage",
            "maintenance needs an action: --vacuum",
        );
    }

    let (_dir, db) = match open_writable() {
        Ok(value) => value,
        Err((code, message)) => return fail(json_mode, code, error_kind_for(code), &message),
    };
    // 手动触发就是「现在做」：不等退避，也不要求库上已经挂过待办标记。
    match db.vacuum_storage(true) {
        Ok(outcome) => report(json_mode, outcome),
        Err(error) => {
            let (code, kind) = exit_code_for(&error);
            fail(json_mode, code, kind, &user_text(&error))
        }
    }
}

fn report(json_mode: bool, outcome: StorageVacuumOutcome) -> u8 {
    let (code, payload, human) = match outcome {
        StorageVacuumOutcome::Vacuumed {
            before_bytes,
            after_bytes,
        } => {
            let reclaimed = before_bytes.saturating_sub(after_bytes);
            (
                EXIT_OK,
                serde_json::json!({
                    "ok": true,
                    "action": "vacuum",
                    "vacuumed": true,
                    "beforeBytes": before_bytes,
                    "afterBytes": after_bytes,
                    "reclaimedBytes": reclaimed,
                }),
                format!(
                    "Vacuumed the library: {} bytes reclaimed ({} -> {} bytes)",
                    reclaimed, before_bytes, after_bytes
                ),
            )
        }
        StorageVacuumOutcome::NothingPending => (
            EXIT_OK,
            serde_json::json!({
                "ok": true,
                "action": "vacuum",
                "vacuumed": false,
                "reason": "nothing_pending",
            }),
            "Nothing to do: no maintenance is pending.".to_string(),
        ),
        StorageVacuumOutcome::WaitingForRetry { retry_at } => (
            EXIT_BUSY,
            serde_json::json!({
                "ok": false,
                "errorKind": "busy",
                "message": format!("The next attempt is scheduled for {retry_at}"),
            }),
            format!(
                "An earlier attempt failed or could not run; the next one is scheduled for {retry_at}"
            ),
        ),
        StorageVacuumOutcome::Busy => (
            EXIT_BUSY,
            serde_json::json!({
                "ok": false,
                "errorKind": "busy",
                "message": "Another ZeppBridge write is in progress",
            }),
            "Another ZeppBridge write is in progress; try again when it finishes.".to_string(),
        ),
        StorageVacuumOutcome::NotEnoughSpace { required, free } => (
            EXIT_FAILED,
            serde_json::json!({
                "ok": false,
                "errorKind": "insufficient_space",
                "requiredBytes": required,
                "freeBytes": free,
            }),
            format!(
                "Not enough free disk space to vacuum: {required} bytes are needed, {free} are free. \
                 VACUUM rewrites the whole file, so it needs room for a second copy."
            ),
        ),
        StorageVacuumOutcome::Failed { message, retry_at } => (
            EXIT_DATABASE,
            serde_json::json!({
                "ok": false,
                "errorKind": "database",
                "message": message,
                "retryAt": retry_at.to_rfc3339(),
            }),
            format!("Vacuuming the library failed; the next attempt is scheduled for {retry_at}"),
        ),
    };
    if json_mode {
        println!(
            "{}",
            serde_json::to_string_pretty(&payload).unwrap_or_else(|_| "{}".into())
        );
    } else if code == EXIT_OK {
        println!("{human}");
    } else {
        eprintln!("{human}");
    }
    code
}
