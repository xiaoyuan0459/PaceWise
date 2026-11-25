//! 成绩跑力与比赛成绩预测。
//!
//! 和即时跑力不同，这里不看心率：输入是一段真实的 5K/10K 成绩，用 Daniels
//! 的 VDOT 公式换算成跑力，再反解出其他距离的等效成绩。成绩跑力衡量的是
//! 「最近跑出过什么」，因此不受表带心率、天气和稳定段筛选的影响。
//!
//! 公式来自 Jack Daniels' Running Formula：
//!
//! ```text
//! v = 距离(米) / 时间(分钟)
//! VO2 = -4.60 + 0.182258 * v + 0.000104 * v^2
//! %VO2max = 0.8 + 0.1894393 * e^(-0.012778 * t) + 0.2989558 * e^(-0.1932605 * t)
//! VDOT = VO2 / %VO2max
//! ```
//!
//! 预测成绩是 VDOT 的逆运算，用二分求时间；不套 Riegel 指数，避免两条公式
//! 互相打架。

use serde::Serialize;

/// 成绩跑力取最近这段时间内的最佳 5K/10K。
pub const PERFORMANCE_WINDOW_DAYS: i64 = 180;

/// 参与成绩跑力的距离：5 公里和 10 公里。
pub const PERFORMANCE_DISTANCE_5K_M: f64 = 5_000.0;
pub const PERFORMANCE_DISTANCE_10K_M: f64 = 10_000.0;

/// 比分预测的四个常用距离。
pub const RACE_DISTANCES_M: [f64; 4] = [5_000.0, 10_000.0, 21_097.5, 42_195.0];

/// 合法的 VDOT 区间。低于 10 的输入基本是走路，高于 95 只可能是数据错误。
const MIN_VDOT: f64 = 10.0;
const MAX_VDOT: f64 = 95.0;

/// 合法的成绩时间区间（秒）。5 公里世界纪录约 12 分钟，马拉松世界纪录约 2 小时；
/// 上下限留足业余空间，同时挡住明显错误的输入。
const MIN_PERFORMANCE_SECONDS: f64 = 300.0;
const MAX_PERFORMANCE_SECONDS: f64 = 6.0 * 3600.0;

/// 一个完整公里的分段，用于在训练里找最快连续窗口。
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SplitEffort {
    pub distance_m: f64,
    pub duration_seconds: f64,
    /// 不足一公里的收尾段不参与成绩窗口。
    pub partial: bool,
}

/// 一次比赛距离的成绩预测。
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RacePrediction {
    pub distance_m: f64,
    pub time_seconds: i64,
    pub pace_sec_per_km: f64,
}

/// 由一段成绩反推 Daniels VDOT。输入不合理时返回 `None`。
pub fn vdot(distance_m: f64, duration_seconds: f64) -> Option<f64> {
    let value = raw_vdot(distance_m, duration_seconds)?;
    (value.is_finite() && (MIN_VDOT..=MAX_VDOT).contains(&value)).then(|| round1(value))
}

/// 不截断 VDOT 的原始公式。预测时二分要用它：慢到 6 小时也会算出负数，
/// 那是「太慢」而不是「输入非法」，不能让二分提前放弃。
fn raw_vdot(distance_m: f64, duration_seconds: f64) -> Option<f64> {
    if !distance_m.is_finite()
        || !duration_seconds.is_finite()
        || !(1_000.0..=50_000.0).contains(&distance_m)
        || !(MIN_PERFORMANCE_SECONDS..=MAX_PERFORMANCE_SECONDS).contains(&duration_seconds)
    {
        return None;
    }
    let minutes = duration_seconds / 60.0;
    let velocity = distance_m / minutes;
    let oxygen = -4.60 + 0.182258 * velocity + 0.000104 * velocity * velocity;
    let percent =
        0.8 + 0.1894393 * (-0.012778 * minutes).exp() + 0.2989558 * (-0.1932605 * minutes).exp();
    if percent <= 0.0 {
        return None;
    }
    Some(oxygen / percent)
}

/// 用 VDOT 预测某个距离的成绩（秒）。二分求解 `vdot(distance, t) == power`。
pub fn predict_time(distance_m: f64, power: f64) -> Option<f64> {
    if !distance_m.is_finite()
        || !(1_000.0..=50_000.0).contains(&distance_m)
        || !power.is_finite()
        || !(MIN_VDOT..=MAX_VDOT).contains(&power)
    {
        return None;
    }
    let mut low = MIN_PERFORMANCE_SECONDS;
    let mut high = MAX_PERFORMANCE_SECONDS;
    for _ in 0..80 {
        let middle = (low + high) / 2.0;
        let value = raw_vdot(distance_m, middle)?;
        if value > power {
            low = middle;
        } else {
            high = middle;
        }
    }
    let seconds = (low + high) / 2.0;
    seconds.is_finite().then_some(seconds)
}

/// 四个常用距离的预测成绩。算不出来时返回空列表。
pub fn race_predictions(power: f64) -> Vec<RacePrediction> {
    let mut predictions = Vec::with_capacity(RACE_DISTANCES_M.len());
    for distance_m in RACE_DISTANCES_M {
        let Some(seconds) = predict_time(distance_m, power) else {
            return Vec::new();
        };
        predictions.push(RacePrediction {
            distance_m,
            time_seconds: seconds.round() as i64,
            pace_sec_per_km: round1(seconds * 1000.0 / distance_m),
        });
    }
    predictions
}

/// 一个训练强度区间的配速范围。`fast_sec_km` 是快端，`slow_sec_km` 是慢端。
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TrainingPaceZone {
    pub key: &'static str,
    pub fast_sec_km: f64,
    pub slow_sec_km: f64,
}

/// Daniels 训练强度占跑力的比例。轻松跑最慢，速度反复最快。
const TRAINING_INTENSITIES: [(&str, f64, f64); 6] = [
    ("easy", 0.60, 0.70),
    ("marathon", 0.72, 0.80),
    ("threshold", 0.84, 0.88),
    ("anaerobic", 0.88, 0.93),
    ("interval", 0.95, 1.00),
    ("repetition", 1.03, 1.08),
];

/// 由跑力换算各强度配速。跑力无效时返回空列表。
///
/// 配速来自 Daniels 的 VO2 公式反解，强度比例是可解释的近似值；和原版
/// 查表会有几秒出入，但随跑力升降的方向和相对关系一致。
pub fn training_paces(power: f64) -> Vec<TrainingPaceZone> {
    if !power.is_finite() || !(MIN_VDOT..=MAX_VDOT).contains(&power) {
        return Vec::new();
    }
    let mut zones = Vec::with_capacity(TRAINING_INTENSITIES.len());
    for (key, low, high) in TRAINING_INTENSITIES {
        let (Some(fast), Some(slow)) = (
            pace_at_intensity(power, high),
            pace_at_intensity(power, low),
        ) else {
            return Vec::new();
        };
        zones.push(TrainingPaceZone {
            key,
            fast_sec_km: round1(fast),
            slow_sec_km: round1(slow),
        });
    }
    zones
}

fn pace_at_intensity(power: f64, intensity: f64) -> Option<f64> {
    let oxygen = power * intensity;
    let a = 0.000104;
    let b = 0.182258;
    let c = -4.60 - oxygen;
    let discriminant = b * b - 4.0 * a * c;
    if discriminant <= 0.0 {
        return None;
    }
    let velocity = (-b + discriminant.sqrt()) / (2.0 * a);
    if !velocity.is_finite() || velocity <= 0.0 {
        return None;
    }
    let pace = 60_000.0 / velocity;
    (pace.is_finite() && (120.0..=1_200.0).contains(&pace)).then_some(pace)
}

/// 在一组连续分段里找覆盖 `target_m` 的最快窗口。
///
/// 返回 `(目标距离, 等效时间秒)`。窗口从完整公里开始；目标落在某个分段中间
/// 时按比例取该段的一部分，所以半马、全马这种带零头的距离也能从整公里分段
/// 里算出来。分段口径明显不对（例如按英里切）时直接放弃。
pub fn best_window(splits: &[SplitEffort], target_m: f64) -> Option<(f64, f64)> {
    if splits.is_empty() || !target_m.is_finite() || target_m <= 0.0 {
        return None;
    }
    let mut best: Option<f64> = None;
    for start in 0..splits.len() {
        // 不能从半个分段中间开始。
        if splits[start].partial {
            continue;
        }
        let mut distance = 0.0;
        let mut duration = 0.0;
        for split in &splits[start..] {
            if !split.distance_m.is_finite()
                || !(0.0..=1_100.0).contains(&split.distance_m)
                || !split.duration_seconds.is_finite()
                || split.duration_seconds <= 0.0
            {
                break;
            }
            if distance + split.distance_m < target_m {
                distance += split.distance_m;
                duration += split.duration_seconds;
                continue;
            }
            let remaining = target_m - distance;
            if remaining > 0.0 {
                duration += split.duration_seconds * (remaining / split.distance_m);
            }
            best = Some(best.map_or(duration, |current| current.min(duration)));
            break;
        }
    }
    best.map(|seconds| (target_m, seconds))
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
