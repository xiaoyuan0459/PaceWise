//! 跑力五维能力分析模型：有氧耐力、速度潜力、乳酸阈值、配速控制、跑步经济。
//!
//! 每项维度完全依赖运动学、生物力学和生理遥测独立评分；缺失维度保持 `None`，
//! 不拿平均跑力伪造缺测分量。

use serde::Serialize;

use super::effective_prediction_power;

/// 五维能力分析的聚合输入。
#[derive(Debug, Clone, Copy, Default)]
pub struct AbilityInput {
    pub current_power: Option<f64>,
    pub performance_power: Option<f64>,
    /// `<= 5K` 最好竞速/分段 VDOT。
    pub best_short_power: Option<f64>,
    /// `10K–15K` 最好稳态 Tempo / 阈值 VDOT。
    pub best_threshold_power: Option<f64>,
    /// 手表测得的乳酸阈值配速 (秒/公里)。
    pub threshold_pace_sec_km: Option<f64>,
    /// 近 4 周周均跑量 (km)。
    pub weekly_distance_km: Option<f64>,
    /// 窗口内单次最长跑步距离 (km)。
    pub longest_run_km: Option<f64>,
    /// 当前 Banister 体能 CTL (日均 TRIMP 尺度)。
    pub fitness_ctl: Option<f64>,
    /// 长距离 (`>= 45m`) 后半程心率/速度漂移解耦中位数 (%)。
    pub durability_decoupling_pct: Option<f64>,
    /// 路跑连续公里配速变异系数中位数 (%)。
    pub road_pace_cv_pct: Option<f64>,
    /// 跑步机连续公里配速变异系数中位数 (%)。
    pub treadmill_pace_cv_pct: Option<f64>,
    /// 窗口内稳态有效跑时长占比 (0–1)。
    pub stable_ratio: Option<f64>,
    /// 窗口内平均有氧效率（GAP 速度 ÷ 心率储备）。
    pub aerobic_efficiency: Option<f64>,
    /// 垂直步幅比加权均值 (%)，越小越节省垂直做功。
    pub vertical_ratio_pct: Option<f64>,
    /// 触地占空比 Duty Factor (`t_contact / T_stride`)，完整步幅周期下越弹越接近 0.25–0.36。
    pub duty_factor: Option<f64>,
    /// 核心区平均步频 (spm)。
    pub cadence_spm: Option<f64>,
    /// 左右触地平衡偏移绝对值 `|left - right|` (%)。
    pub ground_contact_balance_delta_pct: Option<f64>,
    /// 各强度配速区暴露时长 (分钟)。
    pub speed_zone_minutes: f64,
    pub threshold_zone_minutes: f64,
    pub aerobic_zone_minutes: f64,
}

/// 单个能力维度的评估结果。
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AbilityDimension {
    /// `endurance` / `speed` / `threshold` / `stability` / `economy`。
    pub key: &'static str,
    /// 绝对能力分 (0..=100)；缺少可靠证据时为 `None`。
    pub score: Option<f64>,
    /// 相对基线预期能力的偏离分：正数为强项，负数为短板。
    pub balance_delta: Option<f64>,
    /// 雷达图绘制半径 (0.0..=1.0)。
    pub normalized: Option<f64>,
}

/// 五维跑力画像：各维度分数、跑者类型归因与优先短板提示。
#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RunningAbilityProfile {
    pub baseline_power: Option<f64>,
    pub dimensions: Vec<AbilityDimension>,
    /// `balanced` / `aerobic` / `speed` / `threshold` / `steady` / `economical` / `insufficient`。
    pub profile_type: &'static str,
    pub strongest_dimension: Option<&'static str>,
    pub limiting_dimension: Option<&'static str>,
    pub covered_dimensions: u8,
}

fn power_to_score(power: f64) -> f64 {
    (12.0 + power * 1.15).clamp(15.0, 98.0)
}

fn threshold_pace_to_vdot(pace_sec_km: f64) -> Option<f64> {
    if !pace_sec_km.is_finite() || !(120.0..=900.0).contains(&pace_sec_km) {
        return None;
    }
    let velocity_m_min = 60_000.0 / pace_sec_km;
    let vo2 = -4.60 + 0.182258 * velocity_m_min + 0.000104 * velocity_m_min * velocity_m_min;
    // 乳酸阈值约对应 88% VO2max。
    let estimated = vo2 / 0.88;
    (estimated.is_finite() && (15.0..=95.0).contains(&estimated)).then_some(estimated)
}

fn score_endurance(input: &AbilityInput, base_power: Option<f64>) -> Option<f64> {
    let mut sum = 0.0;
    let mut weight = 0.0;

    if let Some(decoupling) = input.durability_decoupling_pct.filter(|v| v.is_finite()) {
        // 1.5% 解耦 -> ~90分；5% -> ~69分；10% -> ~42分。
        let decoupling_score = (98.0 - (decoupling - 0.5).max(0.0) * 5.8).clamp(25.0, 96.0);
        sum += decoupling_score * 0.45;
        weight += 0.45;
    }
    if let Some(wk_km) = input
        .weekly_distance_km
        .filter(|v| v.is_finite() && *v > 0.0)
    {
        let vol_score = (32.0 + (wk_km / 70.0).min(1.1) * 56.0).clamp(25.0, 95.0);
        sum += vol_score * 0.25;
        weight += 0.25;
    }
    if let Some(ctl) = input.fitness_ctl.filter(|v| v.is_finite() && *v >= 0.0) {
        //日均 TRIMP CTL: 25 -> ~55分, 60 -> ~78分, 95 -> ~92分。
        let ctl_score = (30.0 + (ctl / 90.0).min(1.1) * 58.0).clamp(25.0, 95.0);
        sum += ctl_score * 0.20;
        weight += 0.20;
    }
    if input.aerobic_zone_minutes >= 20.0 {
        let base_min_score =
            (45.0 + (input.aerobic_zone_minutes / 360.0).min(1.0) * 45.0).clamp(35.0, 92.0);
        sum += base_min_score * 0.15;
        weight += 0.15;
    }
    if let Some(longest) = input.longest_run_km.filter(|v| v.is_finite() && *v >= 5.0) {
        let long_score = (35.0 + ((longest - 5.0) / 25.0).clamp(0.0, 1.0) * 55.0).clamp(35.0, 92.0);
        sum += long_score * 0.15;
        weight += 0.15;
    }
    if weight <= 0.0 {
        return None;
    }
    let measured = sum / weight;
    Some(match base_power {
        Some(power) => round1((measured * 0.72 + power_to_score(power) * 0.28).clamp(15.0, 98.0)),
        None => round1(measured.clamp(15.0, 98.0)),
    })
}

fn score_speed(input: &AbilityInput, base_power: Option<f64>) -> Option<f64> {
    let short_vdot = input.best_short_power.filter(|v| v.is_finite() && *v > 0.0);
    let anchor = short_vdot.or(base_power)?;
    if short_vdot.is_none() && input.speed_zone_minutes <= 0.0 {
        return None;
    }
    let base = power_to_score(anchor);
    let bonus = ((input.speed_zone_minutes / 30.0).min(1.0) * 6.0)
        + if let (Some(s), Some(b)) = (short_vdot, base_power) {
            ((s - b) * 1.4).clamp(-8.0, 10.0)
        } else {
            0.0
        };
    Some(round1((base + bonus).clamp(15.0, 98.0)))
}

fn score_threshold(input: &AbilityInput, base_power: Option<f64>) -> Option<f64> {
    let mut sum = 0.0;
    let mut weight = 0.0;
    if let Some(vdot) = input.threshold_pace_sec_km.and_then(threshold_pace_to_vdot) {
        sum += power_to_score(vdot) * 0.55;
        weight += 0.55;
    }
    if let Some(tempo_vdot) = input
        .best_threshold_power
        .filter(|v| v.is_finite() && *v > 0.0)
    {
        sum += power_to_score(tempo_vdot) * 0.45;
        weight += 0.45;
    }
    if input.threshold_zone_minutes >= 10.0 {
        // 每周 45–55 分钟有效阈值刺激已充分；过长不会无限涨阈值。
        let t_min_score =
            (52.0 + (input.threshold_zone_minutes / 55.0).min(1.0) * 38.0).clamp(45.0, 94.0);
        sum += t_min_score * 0.25;
        weight += 0.25;
    }
    if weight <= 0.0 {
        return None;
    }
    let measured = sum / weight;
    Some(match base_power {
        Some(power) => round1((measured * 0.78 + power_to_score(power) * 0.22).clamp(15.0, 98.0)),
        None => round1(measured.clamp(15.0, 98.0)),
    })
}

fn score_stability(input: &AbilityInput) -> Option<f64> {
    let cv_pct = match (input.road_pace_cv_pct, input.treadmill_pace_cv_pct) {
        (Some(road), Some(tread)) => Some(road * 0.7 + tread * 0.3),
        (Some(road), None) => Some(road),
        (None, Some(tread)) => Some(tread),
        (None, None) => None,
    }
    .filter(|v| v.is_finite() && *v >= 0.0);

    let mut sum = 0.0;
    let mut weight = 0.0;
    if let Some(cv) = cv_pct {
        // CV <= 1.5% -> ~93分; 3.5% -> ~77分; 6.0% -> ~58分; >= 10% -> ~30分。
        let cv_score = (98.0 - (cv - 0.8).max(0.0) * 7.6).clamp(20.0, 97.0);
        sum += cv_score * 0.70;
        weight += 0.70;
    }
    if let Some(ratio) = input.stable_ratio.filter(|v| v.is_finite() && *v > 0.0) {
        let stable_score = (32.0 + ratio.clamp(0.0, 1.0) * 62.0).clamp(32.0, 94.0);
        sum += stable_score * 0.30;
        weight += 0.30;
    }
    (weight > 0.0).then(|| round1((sum / weight).clamp(15.0, 98.0)))
}

fn score_economy(input: &AbilityInput) -> Option<f64> {
    let mut sum = 0.0;
    let mut weight = 0.0;

    if let Some(vr) = input
        .vertical_ratio_pct
        .filter(|v| v.is_finite() && *v > 0.0)
    {
        // 垂直步幅比 6.0% -> 94分, 8.0% -> 76分, 10.5% -> 53分。
        let vr_score = (96.0 - (vr - 5.8).max(0.0) * 9.0).clamp(25.0, 96.0);
        sum += vr_score * 0.40;
        weight += 0.40;
    }
    if let Some(df) = input
        .duty_factor
        .filter(|v| v.is_finite() && (0.15..=0.65).contains(v))
    {
        // Duty Factor t_c / T_stride: 理想 0.26..0.34 -> ~90分, >0.38 重触地惩罚。
        let df_score = (95.0 - (df - 0.26).max(0.0) * 320.0).clamp(28.0, 96.0);
        sum += df_score * 0.30;
        weight += 0.30;
    }
    if let Some(cadence) = input
        .cadence_spm
        .filter(|v| v.is_finite() && (120.0..=230.0).contains(v))
    {
        let diff = (cadence - 180.0).abs();
        let cad_score = (93.0 - (diff - 4.0).max(0.0) * 2.2).clamp(35.0, 93.0);
        sum += cad_score * 0.20;
        weight += 0.20;
    }
    if let Some(delta) = input
        .ground_contact_balance_delta_pct
        .filter(|v| v.is_finite() && *v >= 0.0)
    {
        let sym_score = (94.0 - delta * 8.5).clamp(35.0, 94.0);
        sum += sym_score * 0.10;
        weight += 0.10;
    }
    if weight > 0.0 {
        return Some(round1((sum / weight).clamp(20.0, 97.0)));
    }
    // 无步态传感器数据时，用有氧效率 (GAP速度 / HRR) 评估宏观代谢经济性，缺测时不返回。
    input
        .aerobic_efficiency
        .filter(|v| v.is_finite() && *v > 0.0)
        .map(|eff| round1((25.0 + eff * 11.5).clamp(20.0, 95.0)))
}

/// 根据生理及生物力学输入生成五维能力画像。
pub fn evaluate_ability_profile(input: AbilityInput) -> RunningAbilityProfile {
    let baseline_power = effective_prediction_power(input.current_power, input.performance_power);
    let expected = baseline_power.map(power_to_score);

    let raw_scores = [
        ("endurance", score_endurance(&input, baseline_power)),
        ("speed", score_speed(&input, baseline_power)),
        ("threshold", score_threshold(&input, baseline_power)),
        ("stability", score_stability(&input)),
        ("economy", score_economy(&input)),
    ];

    let mut covered_dimensions = 0u8;
    let mut strongest: Option<(&'static str, f64)> = None;
    let mut limiting: Option<(&'static str, f64)> = None;
    let mut dimensions = Vec::with_capacity(5);

    for (key, score) in raw_scores {
        if let Some(value) = score {
            covered_dimensions += 1;
            if strongest.is_none_or(|(_, best)| value > best) {
                strongest = Some((key, value));
            }
            if limiting.is_none_or(|(_, worst)| value < worst) {
                limiting = Some((key, value));
            }
        }
        let balance_delta = score.zip(expected).map(|(s, exp)| round1(s - exp));
        let normalized = score.map(|s| round3((s / 100.0).clamp(0.12, 1.0)));
        dimensions.push(AbilityDimension {
            key,
            score,
            balance_delta,
            normalized,
        });
    }

    let profile_type = match (covered_dimensions, strongest, limiting) {
        (0 | 1, _, _) => "insufficient",
        (_, Some((_, top)), Some((_, low))) if top - low <= 7.0 => "balanced",
        (_, Some((top_key, _)), _) => match top_key {
            "endurance" => "aerobic",
            "speed" => "speed",
            "threshold" => "threshold",
            "stability" => "steady",
            "economy" => "economical",
            _ => "balanced",
        },
        _ => "insufficient",
    };

    RunningAbilityProfile {
        baseline_power,
        dimensions,
        profile_type,
        strongest_dimension: strongest.map(|(k, _)| k),
        limiting_dimension: (covered_dimensions >= 2)
            .then_some(limiting.map(|(k, _)| k))
            .flatten(),
        covered_dimensions,
    }
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

fn round3(value: f64) -> f64 {
    (value * 1_000.0).round() / 1_000.0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn empty_input_produces_insufficient_with_no_fake_scores() {
        let profile = evaluate_ability_profile(AbilityInput::default());
        assert_eq!(profile.profile_type, "insufficient");
        assert_eq!(profile.covered_dimensions, 0);
        assert!(profile.dimensions.iter().all(|d| d.score.is_none()));
    }

    #[test]
    fn high_biomechanical_economy_and_low_decoupling_yield_balanced_scores() {
        let profile = evaluate_ability_profile(AbilityInput {
            current_power: Some(50.0),
            performance_power: Some(51.0),
            best_short_power: Some(51.5),
            best_threshold_power: Some(50.5),
            threshold_pace_sec_km: Some(252.0),
            weekly_distance_km: Some(55.0),
            longest_run_km: Some(24.0),
            fitness_ctl: Some(68.0),
            durability_decoupling_pct: Some(2.2),
            road_pace_cv_pct: Some(2.1),
            stable_ratio: Some(0.85),
            vertical_ratio_pct: Some(7.0),
            duty_factor: Some(0.28),
            cadence_spm: Some(182.0),
            aerobic_zone_minutes: 220.0,
            threshold_zone_minutes: 45.0,
            speed_zone_minutes: 15.0,
            ..AbilityInput::default()
        });
        assert_eq!(profile.covered_dimensions, 5);
        assert!(profile.baseline_power.is_some());
        for d in &profile.dimensions {
            assert!(
                d.score.unwrap() >= 70.0,
                "{} scored low: {:?}",
                d.key,
                d.score
            );
        }
    }

    #[test]
    fn poor_decoupling_pulls_endurance_below_speed() {
        let profile = evaluate_ability_profile(AbilityInput {
            current_power: Some(48.0),
            best_short_power: Some(54.0),
            speed_zone_minutes: 25.0,
            durability_decoupling_pct: Some(11.5),
            weekly_distance_km: Some(18.0),
            ..AbilityInput::default()
        });
        let endurance = profile
            .dimensions
            .iter()
            .find(|d| d.key == "endurance")
            .unwrap()
            .score
            .unwrap();
        let speed = profile
            .dimensions
            .iter()
            .find(|d| d.key == "speed")
            .unwrap()
            .score
            .unwrap();
        assert!(speed > endurance + 15.0);
        assert_eq!(profile.limiting_dimension, Some("endurance"));
        assert_eq!(profile.profile_type, "speed");
    }

    #[test]
    fn physiological_stride_duty_factor_contributes_and_differentiates_economy() {
        let optimal = evaluate_ability_profile(AbilityInput {
            current_power: Some(46.0),
            vertical_ratio_pct: Some(8.0),
            duty_factor: Some(0.33),
            cadence_spm: Some(180.0),
            ..AbilityInput::default()
        });
        let heavier = evaluate_ability_profile(AbilityInput {
            current_power: Some(46.0),
            vertical_ratio_pct: Some(8.0),
            duty_factor: Some(0.40),
            cadence_spm: Some(180.0),
            ..AbilityInput::default()
        });
        let optimal_econ = optimal
            .dimensions
            .iter()
            .find(|d| d.key == "economy")
            .unwrap()
            .score
            .unwrap();
        let heavier_econ = heavier
            .dimensions
            .iter()
            .find(|d| d.key == "economy")
            .unwrap()
            .score
            .unwrap();
        assert!(optimal_econ >= 75.0);
        assert!(
            optimal_econ > heavier_econ,
            "stride duty factor 0.33 ({optimal_econ}) should score above 0.40 ({heavier_econ})"
        );
    }
}
