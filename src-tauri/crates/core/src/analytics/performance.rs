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

/// 从训练分段里找成绩证据的距离。3K / 15K 让短距离和长距离之间都有锚点，
/// 半马和全马则直接对应比赛距离。
pub const PERFORMANCE_EVIDENCE_DISTANCES_M: [f64; 6] =
    [3_000.0, 5_000.0, 10_000.0, 15_000.0, 21_097.5, 42_195.0];

/// 比分预测的四个常用距离。
pub const RACE_DISTANCES_M: [f64; 4] = [5_000.0, 10_000.0, 21_097.5, 42_195.0];

/// Riegel 耐力换算的默认指数。距离越长，配速衰减越明显。
pub const RIEGEL_DEFAULT_EXPONENT: f64 = 1.06;
/// 个性化指数的合理范围；超出范围说明证据本身不可靠。
pub const RIEGEL_MIN_EXPONENT: f64 = 1.03;
pub const RIEGEL_MAX_EXPONENT: f64 = 1.12;

/// 合法的 VDOT 区间。低于 10 的输入基本是走路，高于 95 只可能是数据错误。
const MIN_VDOT: f64 = 10.0;
const MAX_VDOT: f64 = 95.0;

/// 合法的成绩时间区间（秒）。5 公里世界纪录约 12 分钟，马拉松世界纪录约 2 小时；
/// 上下限留足业余空间，同时挡住明显错误的输入。
const MIN_PERFORMANCE_SECONDS: f64 = 300.0;
const MAX_PERFORMANCE_SECONDS: f64 = 6.0 * 3600.0;

/// 预测成绩的耐力衰减与训练背景参数：结合心肺漂移解耦与周跑量对长距离比赛做动力学修正。
#[derive(Debug, Clone, Copy, Default)]
pub struct PredictionKinematics {
    /// 个性化或默认 Riegel 耐力指数（1.03–1.12）。
    pub base_exponent: f64,
    /// `>= 45` 分钟平路长跑的后段心率/速度解耦中位数（%）。
    pub median_decoupling_pct: Option<f64>,
    /// 近 4 周周均跑量（km）。
    pub weekly_km: Option<f64>,
    /// 近期最长单次跑步距离（米）。
    pub longest_run_m: f64,
}

/// 合成预测基准跑力：优先结合实时生理跑力 (`current_power`) 与近期竞速表现 (`performance_power`)。
///
/// 当两者同时存在时，实时心率跑力占 65% 以敏感捕捉近 2–6 周状态起伏，成绩跑力占 35% 稳定锚点；
/// 仅有一侧数据时独立撑起预测，均缺失则返回 `None`。
pub fn effective_prediction_power(
    current_power: Option<f64>,
    performance_power: Option<f64>,
) -> Option<f64> {
    let valid = |v: Option<f64>| v.filter(|x| x.is_finite() && (MIN_VDOT..=MAX_VDOT).contains(x));
    match (valid(current_power), valid(performance_power)) {
        (Some(cur), Some(perf)) => Some(round1(cur * 0.65 + perf * 0.35)),
        (Some(cur), None) => Some(round1(cur)),
        (None, Some(perf)) => Some(round1(perf)),
        (None, None) => None,
    }
}

/// 根据长跑有氧解耦程度动态修正 Riegel 耐力衰减指数。
pub fn prediction_endurance_exponent(kin: PredictionKinematics) -> f64 {
    let base = if kin.base_exponent.is_finite() && kin.base_exponent > 0.0 {
        kin.base_exponent
            .clamp(RIEGEL_MIN_EXPONENT, RIEGEL_MAX_EXPONENT)
    } else {
        RIEGEL_DEFAULT_EXPONENT
    };
    let drift_adjust = match kin.median_decoupling_pct.filter(|v| v.is_finite()) {
        // 长距离后段解耦低说明线粒体/热适应成熟，耐力衰减更温和；解耦大则说明长程耗竭更陡峭。
        Some(decoupling) if decoupling <= 3.0 => -0.006,
        Some(decoupling) if decoupling > 5.0 => ((decoupling - 5.0) * 0.0025).min(0.025),
        _ => 0.0,
    };
    round3((base + drift_adjust).clamp(1.035, RIEGEL_MAX_EXPONENT))
}

/// 完全由当前预测跑力 + 运动学/生理耐力模型推算目标距离完赛时间（秒），绝不直接照抄历史单次纪录。
pub fn predict_distance_with_kinematics(
    distance_m: f64,
    power: f64,
    kin: PredictionKinematics,
) -> Option<f64> {
    let daniels = predict_time(distance_m, power)?;
    if distance_m <= 10_500.0 {
        return Some(daniels);
    }
    let anchor_10k = predict_time(10_000.0, power)?;
    let exponent = prediction_endurance_exponent(kin);
    let riegel_from_power = anchor_10k * (distance_m / 10_000.0).powf(exponent);
    let base_long = daniels.max(riegel_from_power);

    // 专项有氧跑量或长距离拉练不足时，半马/全马糖原与肌肉疲劳导致后段速率下降。
    let weekly_penalty = match kin.weekly_km.filter(|km| km.is_finite() && *km > 0.0) {
        Some(km) if distance_m >= 40_000.0 && km < 65.0 => {
            ((65.0 - km) / 65.0 * 0.08).clamp(0.0, 0.08)
        }
        Some(km) if distance_m >= 20_000.0 && km < 35.0 => {
            ((35.0 - km) / 35.0 * 0.03).clamp(0.0, 0.03)
        }
        _ => 0.0,
    };
    let long_run_penalty = if kin.longest_run_m > 0.0 {
        let min_spec = if distance_m >= 40_000.0 {
            30_000.0
        } else if distance_m >= 20_000.0 {
            16_000.0
        } else {
            12_000.0
        };
        let max_penalty = if distance_m >= 40_000.0 {
            0.05
        } else if distance_m >= 20_000.0 {
            0.025
        } else {
            0.02
        };
        if kin.longest_run_m < min_spec {
            ((min_spec - kin.longest_run_m) / min_spec * max_penalty).clamp(0.0, max_penalty)
        } else {
            0.0
        }
    } else {
        0.0
    };
    let predicted = base_long * (1.0 + weekly_penalty + long_run_penalty);
    (predicted.is_finite() && predicted > 0.0).then_some(predicted)
}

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

/// Riegel 耐力换算：`T2 = T1 * (D2 / D1)^b`。
///
/// 它不解释生理机制，只描述「同一个人从短距离搬到长距离时配速会掉多少」。
/// 我们用个性化指数（见 [`riegel_exponent`]）把近期成绩外推到半马、全马，
/// 再和 Daniels 的 VDOT 预测取较慢值，避免只拿 5K 成绩高估全马。
pub fn riegel_time(
    distance_m: f64,
    duration_seconds: f64,
    target_m: f64,
    exponent: f64,
) -> Option<f64> {
    if !distance_m.is_finite()
        || !duration_seconds.is_finite()
        || !target_m.is_finite()
        || !(1_000.0..=50_000.0).contains(&distance_m)
        || !(1_000.0..=50_000.0).contains(&target_m)
        || !(300.0..=21_600.0).contains(&duration_seconds)
    {
        return None;
    }
    let exponent = exponent.clamp(RIEGEL_MIN_EXPONENT, RIEGEL_MAX_EXPONENT);
    let seconds = duration_seconds * (target_m / distance_m).powf(exponent);
    (seconds.is_finite() && seconds > 0.0).then_some(seconds)
}

/// 从多次成绩里拟合个性化 Riegel 指数。
///
/// 输入是 `(距离米, 用时秒)`，调用方只传每个距离的最好一次。两两组合里距离
/// 至少相差 20% 才参与，取中位数，避免一两个异常成绩把指数带偏。证据不足
/// 时退回 1.06。
pub fn riegel_exponent(efforts: &[(f64, f64)]) -> f64 {
    let mut exponents = Vec::new();
    for (index, left) in efforts.iter().enumerate() {
        for right in &efforts[index + 1..] {
            let (short, long) = if left.0 <= right.0 {
                (*left, *right)
            } else {
                (*right, *left)
            };
            if !short.0.is_finite()
                || !short.1.is_finite()
                || !long.0.is_finite()
                || !long.1.is_finite()
                || short.0 <= 0.0
                || short.1 <= 0.0
                || long.0 <= 0.0
                || long.1 <= 0.0
            {
                continue;
            }
            let ratio = long.0 / short.0;
            if ratio < 1.2 {
                continue;
            }
            let exponent = (long.1 / short.1).ln() / ratio.ln();
            if exponent.is_finite() && (0.8..=1.3).contains(&exponent) {
                exponents.push(exponent);
            }
        }
    }
    if exponents.is_empty() {
        return RIEGEL_DEFAULT_EXPONENT;
    }
    exponents.sort_by(|left, right| left.partial_cmp(right).unwrap_or(std::cmp::Ordering::Equal));
    let middle = exponents.len() / 2;
    let median = if exponents.len() % 2 == 1 {
        exponents[middle]
    } else {
        (exponents[middle - 1] + exponents[middle]) / 2.0
    };
    round3(median.clamp(RIEGEL_MIN_EXPONENT, RIEGEL_MAX_EXPONENT))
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

/// 一次跑步的平均配速落在哪个训练区间。
///
/// 区间按 Daniels 强度从慢到快排列。落在两段之间的空档时，取更近的那一段；
/// 比最慢区间还慢归入第一段，比最快区间还快归入最后一段。
pub fn pace_zone_index(zones: &[TrainingPaceZone], pace_sec_km: f64) -> Option<usize> {
    if zones.is_empty() || !pace_sec_km.is_finite() || pace_sec_km <= 0.0 {
        return None;
    }
    if let Some(index) = zones
        .iter()
        .position(|zone| pace_sec_km >= zone.fast_sec_km && pace_sec_km <= zone.slow_sec_km)
    {
        return Some(index);
    }
    if zones
        .last()
        .is_some_and(|zone| pace_sec_km < zone.fast_sec_km)
    {
        return Some(zones.len() - 1);
    }
    if zones
        .first()
        .is_some_and(|zone| pace_sec_km > zone.slow_sec_km)
    {
        return Some(0);
    }
    for (index, pair) in zones.windows(2).enumerate() {
        let slower = pair[0];
        let faster = pair[1];
        if pace_sec_km < slower.fast_sec_km && pace_sec_km > faster.slow_sec_km {
            let to_slower = slower.fast_sec_km - pace_sec_km;
            let to_faster = pace_sec_km - faster.slow_sec_km;
            return Some(if to_slower <= to_faster {
                index
            } else {
                index + 1
            });
        }
    }
    Some(0)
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

fn round3(value: f64) -> f64 {
    (value * 1_000.0).round() / 1_000.0
}
