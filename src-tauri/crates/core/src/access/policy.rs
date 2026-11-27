//! MCP 的简化权限：读取日期范围 + 数据类别勾选 + 写入 / 发布开关。
//!
//! 策略存在 `app_meta`，桌面端写、MCP 每次调用实时读。判定仍复用
//! [`TaskGrant`] / [`GrantWindow`] / [`Permit`]，不另写一套裁剪逻辑。

use chrono::{Duration, NaiveDate};
use serde::{Deserialize, Serialize};

use super::{AccessCategory, GrantWindow, TaskGrant};
use crate::models::error::Result;
use crate::storage::Database;

pub const MCP_POLICY_KEY: &str = "mcp_policy_v1";

/// 桌面端可配置的 MCP 权限。缺省 = 全部历史、全部类别、只读。
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", default)]
pub struct McpPolicy {
    /// `None` = 全部历史；`Some(days)` = 最近这些天（含今天）。
    pub read_days: Option<i64>,
    pub workouts: bool,
    pub heart_rate: bool,
    pub cadence: bool,
    pub sleep: bool,
    pub recovery: bool,
    pub training: bool,
    pub body: bool,
    pub route: bool,
    pub journal: bool,
    pub allow_writes: bool,
    pub allow_publish: bool,
}

impl Default for McpPolicy {
    fn default() -> Self {
        Self {
            read_days: None,
            workouts: true,
            heart_rate: true,
            cadence: true,
            sleep: true,
            recovery: true,
            training: true,
            body: true,
            route: true,
            journal: true,
            allow_writes: false,
            allow_publish: false,
        }
    }
}

impl McpPolicy {
    /// 没有任何收窄时，按整库只读处理，整库工具仍然可用。
    pub fn is_unrestricted(&self) -> bool {
        self.read_days.is_none()
            && self.workouts
            && self.heart_rate
            && self.cadence
            && self.sleep
            && self.recovery
            && self.training
            && self.body
            && self.route
            && self.journal
    }

    fn includes(&self, category: AccessCategory) -> bool {
        match category {
            AccessCategory::Workout => self.workouts,
            AccessCategory::Sleep => self.sleep,
            AccessCategory::Recovery => self.recovery,
            AccessCategory::HeartRate | AccessCategory::RestingHr => self.heart_rate,
            AccessCategory::Training => self.training,
            AccessCategory::Body => self.body,
            AccessCategory::PersonalNote | AccessCategory::Attachment => false,
        }
    }

    fn start_date(&self, today: NaiveDate) -> NaiveDate {
        match self.read_days {
            Some(days) => today - Duration::days(days.clamp(1, 3650) - 1),
            None => NaiveDate::from_ymd_opt(1970, 1, 1).expect("1970-01-01 is a valid date"),
        }
    }

    /// 运动字段级排除：心率、步频/步幅、轨迹关掉时，从运动详情里删掉对应字段。
    fn workout_excluded(&self) -> std::collections::BTreeSet<String> {
        let mut excluded = std::collections::BTreeSet::new();
        if !self.heart_rate {
            excluded.extend(["avg_hr", "max_hr", "min_hr"].map(str::to_string));
        }
        if !self.cadence {
            excluded.extend(
                [
                    "avg_cadence_spm",
                    "max_cadence_spm",
                    "avg_stride_cm",
                    "avg_ground_contact_ms",
                    "avg_vertical_oscillation_mm",
                    "avg_vertical_ratio_pct",
                ]
                .map(str::to_string),
            );
        }
        if !self.route {
            excluded.extend(
                [
                    "route",
                    "gps_available",
                    "start_latitude",
                    "start_longitude",
                ]
                .map(str::to_string),
            );
        }
        excluded
    }
}

impl Database {
    /// 读策略；没配置或解析失败时用缺省值。
    pub fn mcp_policy(&self) -> Result<McpPolicy> {
        Ok(self
            .get_app_meta(MCP_POLICY_KEY)?
            .and_then(|value| serde_json::from_str(&value).ok())
            .unwrap_or_default())
    }

    pub fn set_mcp_policy(&self, policy: &McpPolicy) -> Result<()> {
        self.set_app_meta(MCP_POLICY_KEY, &serde_json::to_string(policy)?)
    }

    /// 日期范围内可读的运动 id。给策略授权用；只取列表里可见的那些。
    pub fn workout_ids_between(&self, start: NaiveDate, end: NaiveDate) -> Result<Vec<String>> {
        let mut stmt = self.conn.prepare(
            "SELECT workout_id FROM workouts_visible
              WHERE date(start_time, 'localtime') BETWEEN ?1 AND ?2",
        )?;
        let rows = stmt.query_map([start.to_string(), end.to_string()], |row| row.get(0))?;
        Ok(rows.collect::<std::result::Result<Vec<String>, _>>()?)
    }
}

/// 把简化策略展开成内核已有的 `TaskGrant`，交给 `access::authorize`。
pub fn policy_grants(
    db: &Database,
    policy: &McpPolicy,
    today: NaiveDate,
) -> Result<Vec<TaskGrant>> {
    let start = policy.start_date(today);
    let workout_ids = if policy.workouts {
        db.workout_ids_between(start, today)?
    } else {
        Vec::new()
    };
    let excluded = policy.workout_excluded();
    let mut windows = Vec::new();
    for category in [
        AccessCategory::Sleep,
        AccessCategory::Recovery,
        AccessCategory::HeartRate,
        AccessCategory::RestingHr,
        AccessCategory::Training,
        AccessCategory::Body,
    ] {
        if policy.includes(category) {
            if let Some(window) = GrantWindow::new(category, start, today) {
                windows.push(window);
            }
        }
    }
    Ok(vec![TaskGrant {
        task_id: "mcp-policy".into(),
        workout_ids,
        anchor_workout_ids: Vec::new(),
        workout_excluded: excluded,
        windows,
    }])
}

#[cfg(test)]
mod tests {
    use super::*;
    use chrono::Local;

    #[test]
    fn default_policy_is_unrestricted_but_read_only() {
        let policy = McpPolicy::default();
        assert!(policy.is_unrestricted());
        assert!(!policy.allow_writes);
        assert!(!policy.allow_publish);
    }

    #[test]
    fn narrowing_the_range_or_categories_is_not_unrestricted() {
        let policy = McpPolicy {
            read_days: Some(30),
            ..Default::default()
        };
        assert!(!policy.is_unrestricted());
        let policy = McpPolicy {
            cadence: false,
            ..Default::default()
        };
        assert!(!policy.is_unrestricted());
        assert!(policy.workout_excluded().contains("avg_cadence_spm"));
    }

    #[test]
    fn policy_round_trips_through_app_meta() {
        let db = Database::in_memory().unwrap();
        let policy = McpPolicy {
            read_days: Some(90),
            allow_writes: true,
            ..Default::default()
        };
        db.set_mcp_policy(&policy).unwrap();
        assert_eq!(db.mcp_policy().unwrap(), policy);
    }

    #[test]
    fn grants_cover_enabled_categories_and_workouts() {
        let db = Database::in_memory().unwrap();
        let policy = McpPolicy {
            read_days: Some(10),
            sleep: false,
            ..Default::default()
        };
        let today = Local::now().date_naive();
        let grants = policy_grants(&db, &policy, today).unwrap();
        assert_eq!(grants.len(), 1);
        assert!(grants[0]
            .windows
            .iter()
            .any(|window| window.category == AccessCategory::HeartRate));
        assert!(!grants[0]
            .windows
            .iter()
            .any(|window| window.category == AccessCategory::Sleep));
    }
}
