use super::*;
use serde::Serialize;

/// 恢复分以个人基线为中心：平常的一天 65 分，±1 个稳健标准差约 ±12 分。
pub const RECOVERY_SCORE_BASE: f64 = 65.0;
pub const RECOVERY_SCORE_PER_SIGMA: f64 = 12.0;
/// 单个分项的 z 分截断：极端读数不把分数推到 0 或 100。
pub const RECOVERY_Z_CLAMP: f64 = 2.5;
/// 睡眠分项正向 z 分截断：避免超长补觉把低 HRV / 高静息心率拉成高分恢复。
pub const RECOVERY_SLEEP_POS_Z_CLAMP: f64 = 1.0;
/// 三个分项的权重：两项心率信号合计 0.75，睡眠时长 0.25。
pub const RECOVERY_WEIGHT_HRV: f64 = 0.4;
pub const RECOVERY_WEIGHT_RHR: f64 = 0.35;
pub const RECOVERY_WEIGHT_SLEEP: f64 = 0.25;
/// MAD 换算正态标准差的系数（正态假设下）。
const MAD_TO_SIGMA: f64 = 1.4826;
/// 个人离散度的下限：非常稳定的人不该因为 1 ms 的 HRV 波动就拿到极端分。
pub const RECOVERY_SIGMA_FLOOR_HRV_MS: f64 = 3.0;
pub const RECOVERY_SIGMA_FLOOR_RHR_BPM: f64 = 1.5;
pub const RECOVERY_SIGMA_FLOOR_SLEEP_MINUTES: f64 = 20.0;
/// 估算基线需要的最少观测数。
pub const RECOVERY_BASELINE_MIN_OBSERVATIONS: usize = 14;
/// 完全恢复：分数至少要到这里，且至少一项心率信号不比基线差。
pub const FULLY_RECOVERED_MIN_SCORE: u8 = 70;

/// 恢复分用的个人基线：窗口中位数与稳健离散度。
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RecoveryBaseline {
    pub median: f64,
    pub sigma: f64,
}

/// 一天恢复判定需要的输入。缺失就是 `None`，不补 0。
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub struct RecoveryInput {
    pub sleep_minutes: Option<f64>,
    pub sleep_baseline: Option<RecoveryBaseline>,
    pub sleep_hrv: Option<f64>,
    pub hrv_baseline: Option<RecoveryBaseline>,
    pub resting_hr: Option<f64>,
    pub rhr_baseline: Option<RecoveryBaseline>,
}

/// 一个周期内的恢复占比。
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RecoverySummary {
    pub fully_recovered_days: i64,
    pub days_with_data: i64,
    /// 0–100；没有一天有数据时为 `None`。
    pub ratio: Option<f64>,
}

/// 从一段历史读数估个人基线：中位数与 `1.4826 × MAD` 的稳健离散度。
///
/// 离散度按 `sigma_floor` 兜底，非常稳定的人也不会把 z 分放大到极端；观测
/// 不足时返回 `None`，对应分项当天不参与评分。
pub fn personal_baseline(values: &[f64], sigma_floor: f64) -> Option<RecoveryBaseline> {
    let mut observed: Vec<f64> = values
        .iter()
        .copied()
        .filter(|value| value.is_finite() && *value > 0.0)
        .collect();
    if observed.len() < RECOVERY_BASELINE_MIN_OBSERVATIONS {
        return None;
    }
    observed.sort_by(f64::total_cmp);
    let median = (observed[(observed.len() - 1) / 2] + observed[observed.len() / 2]) / 2.0;
    let mut deviations: Vec<f64> = observed
        .iter()
        .map(|value| (value - median).abs())
        .collect();
    deviations.sort_by(f64::total_cmp);
    let mad = (deviations[(deviations.len() - 1) / 2] + deviations[deviations.len() / 2]) / 2.0;
    let sigma = (mad * MAD_TO_SIGMA).max(sigma_floor);
    (sigma.is_finite() && sigma > 0.0).then_some(RecoveryBaseline { median, sigma })
}

/// 计算一天的恢复分。
///
/// 每个分项都是「相对本人近 28 天基线的 z 分」：HRV 越高越好，静息心率越低
/// 越好，睡眠时长越接近甚至高于个人常态越好。哪个分项缺基线或缺读数就不进
/// 加权，其余分项按权重重新归一；三项全缺时没有分数。训练负荷独立计算，
/// 避免把模型疲劳重复计入恢复评估。
pub fn recovery(input: RecoveryInput) -> RecoveryScore {
    let sleep_z = z_score(
        input.sleep_minutes,
        input.sleep_baseline,
        false,
        RECOVERY_SLEEP_POS_Z_CLAMP,
    );
    let hrv_z = z_score(input.sleep_hrv, input.hrv_baseline, false, RECOVERY_Z_CLAMP);
    let rhr_z = z_score(input.resting_hr, input.rhr_baseline, true, RECOVERY_Z_CLAMP);
    let partial = sleep_z.is_none() || hrv_z.is_none() || rhr_z.is_none();

    let mut weighted = 0.0;
    let mut weight_sum = 0.0;
    for (z, weight) in [
        (sleep_z, RECOVERY_WEIGHT_SLEEP),
        (hrv_z, RECOVERY_WEIGHT_HRV),
        (rhr_z, RECOVERY_WEIGHT_RHR),
    ] {
        if let Some(z) = z {
            weighted += z * weight;
            weight_sum += weight;
        }
    }
    if weight_sum <= 0.0 {
        return RecoveryScore {
            score: None,
            fully_recovered: None,
            partial,
            sleep_z,
            hrv_z,
            rhr_z,
        };
    }

    let combined = weighted / weight_sum;
    let score = (RECOVERY_SCORE_BASE + RECOVERY_SCORE_PER_SIGMA * combined)
        .round()
        .clamp(0.0, 100.0) as u8;
    // 完全恢复要求分数够高，并且至少一项心率信号不比基线差；只有睡眠时长
    // 的日子不判定。
    let fully_recovered = if hrv_z.is_none() && rhr_z.is_none() {
        None
    } else {
        Some(
            score >= FULLY_RECOVERED_MIN_SCORE
                && [hrv_z, rhr_z].iter().flatten().any(|z| *z >= 0.0),
        )
    };

    RecoveryScore {
        score: Some(score),
        fully_recovered,
        partial,
        sleep_z,
        hrv_z,
        rhr_z,
    }
}

/// 读数相对基线的 z 分。静息心率越低越好，方向取反；正向增益上限由调用方指定。
fn z_score(
    value: Option<f64>,
    baseline: Option<RecoveryBaseline>,
    lower_is_better: bool,
    pos_clamp: f64,
) -> Option<f64> {
    let value = value.filter(|value| value.is_finite() && *value > 0.0)?;
    let baseline = baseline?;
    let raw = if lower_is_better {
        baseline.median - value
    } else {
        value - baseline.median
    };
    Some((raw / baseline.sigma).clamp(-RECOVERY_Z_CLAMP, pos_clamp))
}

/// 周期恢复占比。`days` 里 `None` 表示那天没有可用数据，从分母里剔除。
pub fn recovery_summary(days: &[Option<bool>]) -> RecoverySummary {
    let days_with_data = days.iter().filter(|day| day.is_some()).count() as i64;
    let fully_recovered_days = days.iter().filter(|day| matches!(day, Some(true))).count() as i64;
    RecoverySummary {
        fully_recovered_days,
        days_with_data,
        ratio: (days_with_data > 0)
            .then(|| (fully_recovered_days as f64 / days_with_data as f64 * 100.0).round()),
    }
}
