//! 可解释的训练质量评分。
//!
//! 分数描述「这次执行得怎么样」，不是医学结论，也不把高强度本身当成好事。
//! 只使用确实存在的分量；缺失数据不补零，而是降低置信度。

use serde::Serialize;

#[derive(Debug, Clone, Copy, Default)]
pub struct QualityInput {
    /// 实际 / 计划。计划按时间或距离可比时才有。
    pub completion: Option<f64>,
    /// 完整公里配速的变异系数。
    pub pace_cv: Option<f64>,
    /// 计划里有间歇时，配速波动是训练内容，不扣分。
    pub has_interval_plan: bool,
    pub planned_hr_low: Option<f64>,
    pub planned_hr_high: Option<f64>,
    pub avg_hr: Option<f64>,
    /// 本次负荷 / 前 28 天平均负荷。
    pub load_ratio: Option<f64>,
    /// 运动当天的恢复分，0–100。
    pub recovery_score: Option<f64>,
    /// 用户跑后自评，1–5。
    pub feedback_rating: Option<u8>,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct QualityComponent {
    pub key: &'static str,
    pub score: u8,
    pub weight: u8,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct QualityScore {
    pub score: Option<u8>,
    /// `excellent` / `good` / `fair` / `poor` / `unknown`。
    pub grade: &'static str,
    /// `high` / `medium` / `low`。
    pub confidence: &'static str,
    pub components: Vec<QualityComponent>,
    /// 稳定的建议码，由界面翻译。
    pub suggestions: Vec<&'static str>,
}

fn clamp_score(value: f64) -> u8 {
    value.round().clamp(0.0, 100.0) as u8
}

fn completion_score(ratio: f64) -> u8 {
    if !ratio.is_finite() || ratio <= 0.0 {
        return 0;
    }
    let mut score = 100.0 - (ratio - 1.0).abs() * 100.0;
    if ratio > 1.25 {
        score -= (ratio - 1.25) * 40.0;
    }
    clamp_score(score)
}

fn pacing_score(cv: f64) -> u8 {
    if !cv.is_finite() || cv < 0.0 {
        return 100;
    }
    clamp_score(100.0 - (cv - 0.02).max(0.0) * 400.0)
}

fn heart_rate_score(low: f64, high: f64, average: f64) -> u8 {
    if !low.is_finite() || !high.is_finite() || !average.is_finite() || high <= low {
        return 100;
    }
    if average >= low && average <= high {
        return 100;
    }
    let outside = if average < low {
        low - average
    } else {
        average - high
    };
    clamp_score(100.0 - outside / (high - low).max(20.0) * 100.0)
}

fn load_recovery_score(load_ratio: Option<f64>, recovery: Option<f64>) -> u8 {
    let mut score = 100.0;
    if let Some(ratio) = load_ratio.filter(|value| value.is_finite() && *value > 0.0) {
        score -= (ratio - 1.5).max(0.0) * 30.0;
    }
    if let Some(recovery) = recovery.filter(|value| value.is_finite()) {
        score -= (60.0 - recovery).max(0.0) * 0.8;
    }
    clamp_score(score)
}

/// 按可用分量加权。没有可评数据时返回 `score = None`，不要制造一个假分数。
pub fn score_quality(input: QualityInput) -> QualityScore {
    let mut components = Vec::new();
    let mut suggestions = Vec::new();

    if let Some(ratio) = input
        .completion
        .filter(|value| value.is_finite() && *value > 0.0)
    {
        let score = completion_score(ratio);
        components.push(QualityComponent {
            key: "completion",
            score,
            weight: 35,
        });
        if ratio < 0.8 {
            suggestions.push("short_session");
        } else if ratio > 1.25 {
            suggestions.push("over_session");
        }
    }
    if let Some(cv) = input
        .pace_cv
        .filter(|value| value.is_finite() && *value >= 0.0)
    {
        if !input.has_interval_plan {
            let score = pacing_score(cv);
            components.push(QualityComponent {
                key: "pacing",
                score,
                weight: 25,
            });
            if cv > 0.08 {
                suggestions.push("pacing_variable");
            }
        }
    }
    if let (Some(low), Some(high), Some(average)) =
        (input.planned_hr_low, input.planned_hr_high, input.avg_hr)
    {
        if low.is_finite() && high.is_finite() && average.is_finite() && high > low {
            let score = heart_rate_score(low, high, average);
            components.push(QualityComponent {
                key: "heart_rate",
                score,
                weight: 25,
            });
            if score < 70 {
                suggestions.push("hr_off_target");
            }
        }
    }
    if input.load_ratio.is_some() || input.recovery_score.is_some() {
        components.push(QualityComponent {
            key: "load_recovery",
            score: load_recovery_score(input.load_ratio, input.recovery_score),
            weight: 15,
        });
    }
    if let Some(rating) = input
        .feedback_rating
        .filter(|rating| (1..=5).contains(rating))
    {
        components.push(QualityComponent {
            key: "feedback",
            score: (rating - 1) * 25,
            weight: 20,
        });
        if rating <= 2 {
            suggestions.push("subjective_fatigue");
        }
    }

    let high_load = input
        .load_ratio
        .is_some_and(|ratio| ratio.is_finite() && ratio > 1.5);
    let low_recovery = input
        .recovery_score
        .is_some_and(|score| score.is_finite() && score < 50.0);
    if high_load || low_recovery {
        suggestions.push("recovery_needed");
    }

    let total_weight: u32 = components
        .iter()
        .map(|component| u32::from(component.weight))
        .sum();
    let score = (total_weight > 0).then(|| {
        clamp_score(
            components
                .iter()
                .map(|component| f64::from(component.score) * f64::from(component.weight))
                .sum::<f64>()
                / f64::from(total_weight),
        )
    });
    let grade = match score {
        Some(value) if value >= 85 => "excellent",
        Some(value) if value >= 70 => "good",
        Some(value) if value >= 55 => "fair",
        Some(_) => "poor",
        None => "unknown",
    };
    let has_plan = input.completion.is_some()
        || (input.planned_hr_low.is_some() && input.planned_hr_high.is_some());
    let confidence = if components.len() >= 3 && has_plan {
        "high"
    } else if components.len() >= 2 {
        "medium"
    } else {
        "low"
    };
    if suggestions.is_empty() {
        suggestions.push(if score.is_some() {
            "maintain_progress"
        } else {
            "more_data"
        });
    }
    suggestions.sort_unstable();
    suggestions.dedup();
    QualityScore {
        score,
        grade,
        confidence,
        components,
        suggestions,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ideal_planned_run_scores_high() {
        let score = score_quality(QualityInput {
            completion: Some(1.0),
            pace_cv: Some(0.02),
            planned_hr_low: Some(140.0),
            planned_hr_high: Some(160.0),
            avg_hr: Some(150.0),
            load_ratio: Some(1.0),
            recovery_score: Some(80.0),
            feedback_rating: Some(5),
            ..QualityInput::default()
        });
        assert_eq!(score.score, Some(100));
        assert_eq!(score.grade, "excellent");
        assert_eq!(score.confidence, "high");
    }

    #[test]
    fn missed_and_overdone_sessions_are_penalized() {
        let short = score_quality(QualityInput {
            completion: Some(0.5),
            ..QualityInput::default()
        });
        let long = score_quality(QualityInput {
            completion: Some(1.5),
            ..QualityInput::default()
        });
        assert!(short.score.unwrap() < 60);
        assert!(long.score.unwrap() < 60);
        assert!(short.suggestions.contains(&"short_session"));
        assert!(long.suggestions.contains(&"over_session"));
    }

    #[test]
    fn interval_pacing_is_not_treated_as_bad_execution() {
        let steady = score_quality(QualityInput {
            completion: Some(1.0),
            pace_cv: Some(0.2),
            ..QualityInput::default()
        });
        let interval = score_quality(QualityInput {
            completion: Some(1.0),
            pace_cv: Some(0.2),
            has_interval_plan: true,
            ..QualityInput::default()
        });
        assert!(steady.score.unwrap() < interval.score.unwrap());
        assert!(steady.suggestions.contains(&"pacing_variable"));
        assert!(!interval.suggestions.contains(&"pacing_variable"));
    }

    #[test]
    fn poor_recovery_and_high_load_reduce_quality() {
        let fresh = score_quality(QualityInput {
            load_ratio: Some(1.0),
            recovery_score: Some(90.0),
            ..QualityInput::default()
        });
        let tired = score_quality(QualityInput {
            load_ratio: Some(2.0),
            recovery_score: Some(35.0),
            ..QualityInput::default()
        });
        assert!(tired.score.unwrap() < fresh.score.unwrap());
        assert!(tired.suggestions.contains(&"recovery_needed"));
    }

    #[test]
    fn missing_data_never_becomes_a_zero_score() {
        let score = score_quality(QualityInput::default());
        assert_eq!(score.score, None);
        assert_eq!(score.grade, "unknown");
        assert_eq!(score.confidence, "low");
        assert_eq!(score.suggestions, vec!["more_data"]);
    }
}
