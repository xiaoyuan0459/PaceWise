use super::*;

/// Banister TRIMP：训练时长 × 心率储备 × 指数强度权重。
///
/// 覆盖足够时积分，短缺口以整次平均心率或已观测负荷速率估算。覆盖不足时只接受
/// 设备提供的平均心率。跳过长断点，并把积分时间归一到运动时长。
pub fn trimp(
    duration_seconds: i64,
    avg_hr: Option<f64>,
    samples: &[TrainingSample],
    thresholds: AthleteThresholds,
) -> Option<f64> {
    if duration_seconds <= 0 {
        return None;
    }
    let duration_f = duration_seconds as f64;

    let mut ordered = samples.to_vec();
    ordered.sort_by_key(|sample| sample.offset_seconds);

    let mut integrated = 0.0;
    let mut covered_seconds = 0i64;
    for pair in ordered.windows(2) {
        let (left, right) = (&pair[0], &pair[1]);
        let dt = right.offset_seconds - left.offset_seconds;
        if !(1..=MAX_SAMPLE_GAP_SECONDS).contains(&dt) || left.offset_seconds < 0 {
            continue;
        }
        let (Some(left_hr), Some(right_hr)) = (
            left.heart_rate.filter(|hr| hr.is_finite() && *hr > 0.0),
            right.heart_rate.filter(|hr| hr.is_finite() && *hr > 0.0),
        ) else {
            continue;
        };
        let Some(effort) = thresholds.effort((left_hr + right_hr) / 2.0) else {
            continue;
        };
        integrated += dt as f64 * trimp_per_second(effort);
        covered_seconds += dt;
    }

    let avg_rate = avg_hr
        .filter(|hr| hr.is_finite() && *hr > 0.0)
        .and_then(|hr| thresholds.effort(hr))
        .map(trimp_per_second);
    let covered = covered_seconds as f64;
    let value = if covered >= duration_f * 0.8 {
        let observed_rate = integrated / covered;
        let used = covered.min(duration_f);
        observed_rate * used + avg_rate.unwrap_or(observed_rate) * (duration_f - used)
    } else {
        avg_rate? * duration_f
    };
    (value > 0.0).then(|| round2(value))
}

fn trimp_per_second(effort: f64) -> f64 {
    effort * 0.64 * (1.92 * effort).exp() / 60.0
}

/// 界面与图表用的日负荷：当日原始 TRIMP 取整。
///
/// 曾经有 ×4 再封顶 1000 的「展示分」，和单次设备负荷、周期 TRIMP 汇总
/// 三种口径并存；现在所有出口共用原始 TRIMP 这一个尺度。
pub fn display_load(trimp: f64) -> u32 {
    trimp.max(0.0).round() as u32
}

/// 按天推进 Banister 的体能 / 疲劳 / 状况。
///
/// `daily_trimp` 必须是连续自然日，缺失的日子用 0 表示——不能跳日，否则衰减
/// 次数就不对了。
pub fn fitness_series(daily_trimp: &[f64]) -> Vec<FitnessPoint> {
    let mut state = BanisterState::default();
    daily_trimp
        .iter()
        .map(|trimp| {
            state = state.advance((*trimp).max(0.0));
            FitnessPoint {
                fitness: state.fitness,
                fatigue: state.fatigue,
                form: state.form(),
            }
        })
        .collect()
}

fn round2(value: f64) -> f64 {
    (value * 100.0).round() / 100.0
}
