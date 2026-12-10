//! 训练分析：跑力、训练负荷、恢复状态、体能/疲劳/状况。
//!
//! 这里只放**纯函数**：输入采样与阈值，输出数值。不读数据库、不发网络请求、不依赖
//! 时间。存储层负责取数、物化和回放；调用方负责把结果写进 `workout_analytics` /
//! `daily_performance`。
//!
//! 参数都可以从配置传入，默认值集中在本文件。算法是公开模型的组合（分段稳定性、
//! 坡度补偿、Daniels 跑力对照、Banister TRIMP 与脉冲响应），不冒充任何闭源商业
//! 算法的精确复刻。

mod ability;
mod load;
mod performance;
mod period;
mod power;
mod quality;
mod recovery;

#[cfg(test)]
mod tests;

pub use ability::*;
pub use load::*;
pub use performance::*;
pub use period::*;
pub use power::*;
pub use quality::*;
pub use recovery::*;

use serde::Serialize;

/// 当前跑力的滚动窗口。
pub const CURRENT_POWER_WINDOW_DAYS: f64 = 42.0;
/// 当前跑力的指数衰减半衰期：越近的即时跑力权重越高。
pub const CURRENT_POWER_HALF_LIFE_DAYS: f64 = 14.0;
/// 少于这么多次有效即时跑力，不给当前跑力。
pub const CURRENT_POWER_MIN_SESSIONS: usize = 3;
/// 有效即时跑力覆盖不到这么多天，不给当前跑力。
pub const CURRENT_POWER_MIN_SPAN_DAYS: f64 = 14.0;

/// 一次训练要产生即时跑力还得过三道门槛：稳定数据至少 10 分钟、整次至少
/// 15 分钟、距离至少 2 公里。短跑和散样本换算出来的数值主要是噪声，不给。
pub const POWER_MIN_STABLE_SECONDS: i64 = 600;
pub const POWER_MIN_DURATION_SECONDS: i64 = 900;
pub const POWER_MIN_DISTANCE_M: f64 = 2_000.0;

/// 当前跑力权重里稳定时长的参考值：稳定满 30 分钟后不再加分。
pub const CURRENT_POWER_STABLE_MINUTES_REF: f64 = 30.0;
/// 置信度对应的权重乘子：稳定段越长、数据越全，这条即时跑力越可信。
pub const CURRENT_POWER_CONFIDENCE_WEIGHT_HIGH: f64 = 1.0;
pub const CURRENT_POWER_CONFIDENCE_WEIGHT_MEDIUM: f64 = 0.6;
pub const CURRENT_POWER_CONFIDENCE_WEIGHT_LOW: f64 = 0.3;

/// 锚定中心的时间窗：拿近 60 天同面训练的加权中位当「今天的典型水平」。
pub const POWER_ANCHOR_CENTER_WINDOW_DAYS: i64 = 60;
/// 锚定中心按新旧加权，半衰期 30 天。
pub const POWER_ANCHOR_CENTER_HALF_LIFE_DAYS: f64 = 30.0;
/// 同面样本少于这个数就不估中心，缩放退回合并中心或 1。
pub const POWER_ANCHOR_MIN_RUNS: usize = 5;
/// 锚定缩放的上下限：心率-配速关系不会短时间翻倍，夹住防坏数据带飞全序列。
pub const POWER_ANCHOR_SCALE_MIN: f64 = 0.5;
pub const POWER_ANCHOR_SCALE_MAX: f64 = 2.0;

/// 稳定段的最短时长（秒）。
pub const STABLE_WINDOW_SECONDS: i64 = 180;
/// 更长的采样间隔视为断点，跑力和训练负荷都不跨断点积分。
pub(crate) const MAX_SAMPLE_GAP_SECONDS: i64 = 30;
/// 一次训练最多取几个稳定段参与加权。
pub const MAX_STABLE_SEGMENTS: usize = 3;
/// 配速变异系数上限。
pub const PACE_CV_LIMIT: f64 = 0.05;
/// 心率变异系数上限。
pub const HR_CV_LIMIT: f64 = 0.03;
/// 稳定段的平均坡度绝对值上限（百分比）。超过这个值不再当作平跑样本。
pub const MAX_ABS_GRADE_PCT: f64 = 12.0;

/// 上坡每 1% 每公里补偿的秒数。
pub const UPHILL_ADJUST_SEC_PER_KM_PER_PCT: f64 = 12.0;
/// 下坡每 1% 每公里补偿的秒数。
pub const DOWNHILL_ADJUST_SEC_PER_KM_PER_PCT: f64 = 8.0;

/// 低于这个速度的采样不参与跑力（走路、停表）。
pub const MIN_SPEED_MPS: f64 = 1.0;
/// 高于这个速度的采样不参与跑力（GPS 抖动、车辆）。
pub const MAX_SPEED_MPS: f64 = 8.0;

/// Banister 体能衰减时间常数（天）。
pub const FITNESS_TAU_DAYS: f64 = 45.0;
/// Banister 疲劳衰减时间常数（天）。
pub const FATIGUE_TAU_DAYS: f64 = 15.0;

/// 运动员的两个心率锚点。缺失时无法算跑力和 TRIMP。
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AthleteThresholds {
    pub max_hr: f64,
    pub resting_hr: f64,
}

impl AthleteThresholds {
    /// 心率储备比例，clamp 到 0–1。心率锚点无效时返回 `None`。
    pub fn effort(&self, heart_rate: f64) -> Option<f64> {
        if !self.max_hr.is_finite()
            || !self.resting_hr.is_finite()
            || self.max_hr <= self.resting_hr
            || !heart_rate.is_finite()
        {
            return None;
        }
        Some(((heart_rate - self.resting_hr) / (self.max_hr - self.resting_hr)).clamp(0.0, 1.0))
    }
}

/// 一条用于分析的采样。时间用相对训练开始的秒数，避免时区与解析依赖。
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TrainingSample {
    pub offset_seconds: i64,
    /// 米/秒。没有速度时给 `None`，不要用 0 代替。
    pub speed_mps: Option<f64>,
    pub heart_rate: Option<f64>,
    pub altitude_m: Option<f64>,
    pub cadence_spm: Option<f64>,
    pub ground_contact_ms: Option<f64>,
    pub vertical_oscillation_mm: Option<f64>,
}

impl TrainingSample {
    pub fn new(offset_seconds: i64) -> Self {
        Self {
            offset_seconds,
            speed_mps: None,
            heart_rate: None,
            altitude_m: None,
            cadence_spm: None,
            ground_contact_ms: None,
            vertical_oscillation_mm: None,
        }
    }

    pub fn with_speed(mut self, speed_mps: f64) -> Self {
        self.speed_mps = Some(speed_mps);
        self
    }

    pub fn with_heart_rate(mut self, heart_rate: f64) -> Self {
        self.heart_rate = Some(heart_rate);
        self
    }

    pub fn with_altitude(mut self, altitude_m: f64) -> Self {
        self.altitude_m = Some(altitude_m);
        self
    }

    pub fn with_biomechanics(
        mut self,
        cadence_spm: Option<f64>,
        ground_contact_ms: Option<f64>,
        vertical_oscillation_mm: Option<f64>,
    ) -> Self {
        self.cadence_spm = cadence_spm;
        self.ground_contact_ms = ground_contact_ms;
        self.vertical_oscillation_mm = vertical_oscillation_mm;
        self
    }
}

/// 即时跑力的可信度。
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum Confidence {
    High,
    Medium,
    Low,
}

impl Confidence {
    fn from_stable_seconds(seconds: i64) -> Self {
        if seconds >= 600 {
            Self::High
        } else if seconds >= STABLE_WINDOW_SECONDS {
            Self::Medium
        } else {
            Self::Low
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::High => "high",
            Self::Medium => "medium",
            Self::Low => "low",
        }
    }

    /// 库里存的文本（`as_str()` 的产物）；认不出按低置信度处理。
    pub fn from_stored(value: &str) -> Self {
        match value {
            "high" => Self::High,
            "medium" => Self::Medium,
            _ => Self::Low,
        }
    }
}

/// 一次训练的即时跑力结果。算不出时 `power` 为 `None`，但稳定段信息仍然返回，
/// 让界面能解释「为什么没有」。
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct InstantPower {
    pub power: Option<f64>,
    pub gap_pace_sec_km: Option<f64>,
    /// 满心率储备下的等效速度（米/秒）。
    pub aerobic_efficiency: Option<f64>,
    pub stable_seconds: i64,
    pub confidence: Confidence,
}

impl InstantPower {
    fn empty() -> Self {
        Self {
            power: None,
            gap_pace_sec_km: None,
            aerobic_efficiency: None,
            stable_seconds: 0,
            confidence: Confidence::Low,
        }
    }
}

/// 当前跑力的一次历史输入。`days_ago` 以当天为 0，向前递增。
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DatedPower {
    pub days_ago: f64,
    pub power: f64,
    /// 数据质量乘子，(0–1]：置信度 × 稳定时长充足度，见 [`power_quality_factor`]。
    pub quality: f64,
}

/// 心率跑力的地面分类。
///
/// 跑步机上配速-心率的对应关系比户外轻松，两类训练不混在一起估当前跑力
/// 和锚定中心。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PowerSurface {
    Outdoor,
    Treadmill,
}

impl PowerSurface {
    /// 训练类型 → 地面分类。跑步机之外的跑步类型都按户外算。
    pub fn from_workout_kind(kind: &str) -> Option<Self> {
        match kind {
            "run" | "trail_running" => Some(Self::Outdoor),
            "treadmill" => Some(Self::Treadmill),
            _ => None,
        }
    }
}

/// 一天的恢复结果。
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RecoveryScore {
    pub score: Option<u8>,
    pub fully_recovered: Option<bool>,
    /// 还有分项缺基线或缺读数时为 true；分数按可用分项加权。
    pub partial: bool,
    /// 相对个人基线的 z 分（±2.5 截断）。静息心率的 z 分方向取反：越高越好。
    pub sleep_z: Option<f64>,
    pub hrv_z: Option<f64>,
    pub rhr_z: Option<f64>,
}

/// Banister 式的负荷响应。两个通道统一为日均 TRIMP 的尺度。
#[derive(Debug, Clone, Copy, Default, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BanisterState {
    pub fitness: f64,
    pub fatigue: f64,
}

impl BanisterState {
    pub fn form(self) -> f64 {
        self.fitness - self.fatigue
    }

    pub fn advance(self, trimp: f64) -> Self {
        let fitness_decay = (-1.0 / FITNESS_TAU_DAYS).exp();
        let fatigue_decay = (-1.0 / FATIGUE_TAU_DAYS).exp();
        // 恒定负荷时两个通道都收敛到相同日均值。短期负荷变化先反映在疲劳通道。
        Self {
            fitness: self.fitness * fitness_decay + trimp * (1.0 - fitness_decay),
            fatigue: self.fatigue * fatigue_decay + trimp * (1.0 - fatigue_decay),
        }
    }
}

/// 连续日负荷推进后的一个点。
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct FitnessPoint {
    pub fitness: f64,
    pub fatigue: f64,
    pub form: f64,
}
