use super::*;

/// 静息基础摄氧量 (mL / kg / min)，Swain-ACSM %VO2R ↔ %HRR 换算基准。
const VO2_REST_ML_KG_MIN: f64 = 3.5;

/// 有效代谢摄氧做功段所需的最低心率储备比例，低于该阈值属于热身/走动，HR 噪声会放大 VDOT。
const MIN_EFFECTIVE_HRR: f64 = 0.25;

/// 坡度平滑与积分窗口参数：抑制 1Hz 气压计抖动，同时避免按每秒距离截断把慢跑和越野跳光。
const ALTITUDE_SMOOTH_WINDOW_SECONDS: f64 = 15.0;
const GRADE_CHUNK_MIN_DISTANCE_M: f64 = 20.0;
const GRADE_CHUNK_TAIL_MIN_DISTANCE_M: f64 = 3.0;

/// 心率漂移（Pa:HR 解耦）参数：跳过开跑前 5 分钟心率爬升，控速后超过 4.5% 才扣减。
const DRIFT_WARMUP_SKIP_SECONDS: i64 = 300;
const DRIFT_POST_WARMUP_MIN_SECONDS: i64 = 600;
const DRIFT_FREE_THRESHOLD: f64 = 0.045;
const DRIFT_PENALTY_SLOPE: f64 = 0.8;
const DRIFT_PENALTY_MAX: f64 = 0.15;

#[derive(Debug, Clone, Copy)]
struct Segment {
    start: usize,
    end: usize,
}

#[derive(Debug, Clone, Copy)]
struct SegmentStats {
    duration_seconds: i64,
    gap_speed_mps: f64,
    mean_hr: f64,
    cardiac_drift: f64,
    economy_factor: f64,
}

/// Minetti et al. (2002) 跑步代谢能量代价多项式：`J / (kg·m)`。
///
/// 在上下起伏地形（包含 `-10%` 以下深下坡的离心制动回升效应）准确反映做功，
/// 返回等效平路消耗倍率调节后的速度乘子。
pub fn minetti_grade_speed_factor(grade_fraction: f64) -> f64 {
    if !grade_fraction.is_finite() {
        return 1.0;
    }
    let i = grade_fraction.clamp(-0.35, 0.35);
    let cost =
        155.4 * i.powi(5) - 30.4 * i.powi(4) - 43.3 * i.powi(3) + 46.3 * i.powi(2) + 19.5 * i + 3.6;
    let metabolic_ratio = (cost / 3.6).clamp(0.65, 3.0);
    // 实测坡跑功率向等效平地配速折算的神经肌肉折中系数约 0.85。
    (1.0 + 0.85 * (metabolic_ratio - 1.0)).clamp(0.75, 2.5)
}

/// Daniels 二次有氧耗氧动力学方程：`VO2 = -4.60 + 0.182258 v + 0.000104 v^2`（`v` 为 m/min）。
fn daniels_vo2_demand(speed_mps: f64) -> f64 {
    let v = (speed_mps * 60.0).max(0.0);
    (-4.60 + 0.182258 * v + 0.000104 * v * v).max(VO2_REST_ML_KG_MIN + 0.5)
}

/// 由稳定的坡度等效速度、心率储备百分比与生物力学经济性估算单段即时跑力。
fn segment_estimated_vdot(gap_speed_mps: f64, effort_hrr: f64, economy_factor: f64) -> Option<f64> {
    if !gap_speed_mps.is_finite() || gap_speed_mps <= 0.0 || effort_hrr < MIN_EFFECTIVE_HRR {
        return None;
    }
    let vo2_demand = daniels_vo2_demand(gap_speed_mps);
    let hrr = effort_hrr.clamp(MIN_EFFECTIVE_HRR, 0.99);
    // Swain %HRR ≈ %VO2R：由储备耗氧占比反解当次生理有氧上限。
    let raw_vdot = VO2_REST_ML_KG_MIN + (vo2_demand - VO2_REST_ML_KG_MIN) / hrr;
    let modulated = raw_vdot * economy_factor;
    (modulated.is_finite() && modulated > 0.0).then_some(modulated.clamp(10.0, 100.0))
}

/// 计算一次训练的即时跑力。
///
/// 采用逐段积分的 Minetti 坡度功率做功、Swain 心率储备—摄氧动力学反解、
/// 心率漂移衰减和（有数据时）步态生物力学经济性调节；折返或绕圈路线不会把上下坡互相抵消。
pub fn instant_power(samples: &[TrainingSample], thresholds: AthleteThresholds) -> InstantPower {
    if samples.len() < 4 {
        return InstantPower::empty();
    }
    let mut ordered = samples.to_vec();
    ordered.sort_by_key(|sample| sample.offset_seconds);

    let mut stats: Vec<(Segment, SegmentStats)> = stable_segments(&ordered)
        .into_iter()
        .filter_map(|segment| segment_stats(&ordered, segment).map(|stats| (segment, stats)))
        .collect();
    stats.sort_by_key(|(_, stats)| std::cmp::Reverse(stats.duration_seconds));

    let stable_seconds: i64 = stats.iter().map(|(_, stats)| stats.duration_seconds).sum();
    let confidence = Confidence::from_stable_seconds(stable_seconds);
    if stats.is_empty() {
        return InstantPower {
            stable_seconds,
            confidence,
            ..InstantPower::empty()
        };
    }

    let mut weight_sum = 0.0;
    let mut gap_pace_sum = 0.0;
    let mut efficiency_sum = 0.0;
    let mut vdot_sum = 0.0;
    for (_, stats) in stats.iter().take(MAX_STABLE_SEGMENTS) {
        let Some(effort) = thresholds.effort(stats.mean_hr) else {
            continue;
        };
        if effort < 0.1 || stats.gap_speed_mps <= 0.0 {
            continue;
        }
        let gap_pace = (1000.0 / stats.gap_speed_mps).clamp(120.0, 1200.0);
        let Some(seg_vdot) =
            segment_estimated_vdot(stats.gap_speed_mps, effort, stats.economy_factor)
        else {
            continue;
        };
        let aerobic_eff = stats.gap_speed_mps / effort;
        if !aerobic_eff.is_finite() || aerobic_eff <= 0.0 {
            continue;
        }
        // 配速控制后效率代价持续恶化说明疲劳在累积；漂移超 4.5% 起温和扣减（上限 15%）。
        let drift_penalty = 1.0
            - ((stats.cardiac_drift - DRIFT_FREE_THRESHOLD).max(0.0) * DRIFT_PENALTY_SLOPE)
                .min(DRIFT_PENALTY_MAX);
        let weight = stats.duration_seconds as f64;
        weight_sum += weight;
        gap_pace_sum += gap_pace * weight;
        efficiency_sum += aerobic_eff * drift_penalty * weight;
        vdot_sum += seg_vdot * drift_penalty * weight;
    }

    if weight_sum <= 0.0 {
        return InstantPower {
            stable_seconds,
            confidence,
            ..InstantPower::empty()
        };
    }

    let gap_pace = gap_pace_sum / weight_sum;
    let efficiency = efficiency_sum / weight_sum;
    let power = vdot_sum / weight_sum;
    InstantPower {
        power: Some(round1(power.clamp(10.0, 100.0))),
        gap_pace_sec_km: Some(round1(gap_pace)),
        aerobic_efficiency: Some(round1(efficiency)),
        stable_seconds,
        confidence,
    }
}

/// 42 天指数加权的当前跑力。样本不足或覆盖太短时返回 `None`。
pub fn current_power(history: &[DatedPower]) -> Option<f64> {
    let valid: Vec<DatedPower> = history
        .iter()
        .copied()
        .filter(|point| {
            point.days_ago.is_finite()
                && (0.0..=CURRENT_POWER_WINDOW_DAYS).contains(&point.days_ago)
                && point.power.is_finite()
                && point.power > 0.0
                && point.quality.is_finite()
                && point.quality > 0.0
        })
        .collect();
    if valid.len() < CURRENT_POWER_MIN_SESSIONS {
        return None;
    }
    let oldest = valid
        .iter()
        .map(|point| point.days_ago)
        .fold(f64::NEG_INFINITY, f64::max);
    let newest = valid
        .iter()
        .map(|point| point.days_ago)
        .fold(f64::INFINITY, f64::min);
    if oldest - newest < CURRENT_POWER_MIN_SPAN_DAYS {
        return None;
    }

    let mut weight_sum = 0.0;
    let mut power_sum = 0.0;
    for point in valid {
        let weight = (-point.days_ago / CURRENT_POWER_HALF_LIFE_DAYS).exp2() * point.quality;
        weight_sum += weight;
        power_sum += point.power * weight;
    }
    (weight_sum > 0.0).then(|| round1(power_sum / weight_sum))
}

/// 一次训练够不够格产生正式的即时跑力。
pub fn power_qualified(
    power: &InstantPower,
    duration_seconds: Option<i64>,
    distance_m: Option<f64>,
) -> bool {
    power.power.is_some()
        && power.stable_seconds >= POWER_MIN_STABLE_SECONDS
        && duration_seconds.is_some_and(|seconds| seconds >= POWER_MIN_DURATION_SECONDS)
        && distance_m.is_some_and(|meters| meters >= POWER_MIN_DISTANCE_M)
}

/// 当前跑力权重的数据质量乘子：置信度 × min(1, 稳定分钟 / 30)。
pub fn power_quality_factor(confidence: Confidence, stable_seconds: i64) -> f64 {
    let confidence_factor = match confidence {
        Confidence::High => CURRENT_POWER_CONFIDENCE_WEIGHT_HIGH,
        Confidence::Medium => CURRENT_POWER_CONFIDENCE_WEIGHT_MEDIUM,
        Confidence::Low => CURRENT_POWER_CONFIDENCE_WEIGHT_LOW,
    };
    let stable_minutes = stable_seconds.max(0) as f64 / 60.0;
    confidence_factor * (stable_minutes / CURRENT_POWER_STABLE_MINUTES_REF).min(1.0)
}

fn stable_segments(samples: &[TrainingSample]) -> Vec<Segment> {
    let mut segments = Vec::new();
    let mut offset = 0;
    for block in samples.chunk_by(|left, right| {
        right.offset_seconds - left.offset_seconds <= MAX_SAMPLE_GAP_SECONDS
    }) {
        let mut accepted = Vec::new();
        let mut end = 0;
        for start in 0..block.len().saturating_sub(3) {
            end = end.max(start + 3);
            while end < block.len()
                && block[end].offset_seconds - block[start].offset_seconds < STABLE_WINDOW_SECONDS
            {
                end += 1;
            }
            if end == block.len() {
                break;
            }
            if is_stable(&block[start..=end]) {
                accepted.push(Segment {
                    start: offset + start,
                    end: offset + end,
                });
            }
        }
        segments.extend(merge_overlapping(accepted));
        offset += block.len();
    }
    segments
}

fn merge_overlapping(segments: Vec<Segment>) -> Vec<Segment> {
    let mut merged: Vec<Segment> = Vec::new();
    for segment in segments {
        match merged.last_mut() {
            Some(last) if segment.start <= last.end => {
                last.end = last.end.max(segment.end);
            }
            _ => merged.push(segment),
        }
    }
    merged
}

fn is_stable(samples: &[TrainingSample]) -> bool {
    let Some(duration) = duration_seconds(samples) else {
        return false;
    };
    if duration < STABLE_WINDOW_SECONDS {
        return false;
    }

    let paces: Vec<f64> = samples
        .iter()
        .filter_map(|sample| sample.speed_mps)
        .filter(|speed| (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(speed))
        .map(|speed| 1000.0 / speed)
        .collect();
    let Some(pace_cv) = coefficient_of_variation(&paces) else {
        return false;
    };
    if pace_cv > PACE_CV_LIMIT {
        return false;
    }

    let heart_rates: Vec<f64> = samples
        .iter()
        .filter_map(|sample| sample.heart_rate)
        .filter(|heart_rate| heart_rate.is_finite() && *heart_rate > 0.0)
        .collect();
    let Some(hr_cv) = coefficient_of_variation(&heart_rates) else {
        return false;
    };
    if hr_cv > HR_CV_LIMIT {
        return false;
    }

    let Some(distance) = integrated_distance(samples) else {
        return false;
    };
    if distance < 50.0 {
        return false;
    }
    let mean_speed = distance / duration as f64;
    if !(MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&mean_speed) {
        return false;
    }

    weighted_abs_grade_pct(samples) <= MAX_ABS_GRADE_PCT
}

fn segment_stats(samples: &[TrainingSample], segment: Segment) -> Option<SegmentStats> {
    let slice = &samples[segment.start..=segment.end];
    let duration = duration_seconds(slice)?;
    if duration <= 0 {
        return None;
    }
    let distance = integrated_distance(slice)?;
    if distance < 50.0 {
        return None;
    }
    let mean_speed = distance / duration as f64;
    if !(MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&mean_speed) {
        return None;
    }
    if heart_rate_coverage(slice) < 0.6 {
        return None;
    }
    let mean_hr = mean_heart_rate(slice)?;
    let gap_speed_mps = integrated_gap_speed(slice).unwrap_or(mean_speed);
    let economy_factor = segment_economy_factor(slice, mean_speed);
    Some(SegmentStats {
        duration_seconds: duration,
        gap_speed_mps,
        mean_hr,
        cardiac_drift: cardiac_drift(slice),
        economy_factor,
    })
}

#[derive(Debug, Clone, Copy)]
struct GradeChunk {
    dist_m: f64,
    dt_s: i64,
    grade_fraction: Option<f64>,
}

/// 按时间居中的海拔滑动平均（±7.5 秒），用于抑制 1Hz 气压计与 GPS 高程抖动。
fn smooth_altitudes(samples: &[TrainingSample]) -> Vec<Option<f64>> {
    let half = ALTITUDE_SMOOTH_WINDOW_SECONDS / 2.0;
    let mut lo = 0usize;
    let mut hi = 0usize;
    let mut sum = 0.0;
    let mut count = 0usize;
    let mut smoothed = Vec::with_capacity(samples.len());
    for sample in samples {
        let t = sample.offset_seconds as f64;
        while hi < samples.len() && (samples[hi].offset_seconds as f64) <= t + half {
            if let Some(alt) = samples[hi].altitude_m.filter(|v| v.is_finite()) {
                sum += alt;
                count += 1;
            }
            hi += 1;
        }
        while lo < hi && (samples[lo].offset_seconds as f64) < t - half {
            if let Some(alt) = samples[lo].altitude_m.filter(|v| v.is_finite()) {
                sum -= alt;
                count -= 1;
            }
            lo += 1;
        }
        smoothed.push((count > 0).then(|| sum / count as f64));
    }
    smoothed
}

/// 按 ≥20 米水平距离块聚合平滑高程变化，适配 1Hz 采样下的慢速爬坡与起伏路段。
fn grade_chunks(samples: &[TrainingSample]) -> Vec<GradeChunk> {
    if samples.len() < 2 {
        return Vec::new();
    }
    let smoothed = smooth_altitudes(samples);
    let mut chunks = Vec::new();
    let mut chunk_dist = 0.0;
    let mut chunk_dt = 0i64;
    let mut chunk_start_alt: Option<f64> = None;
    let mut chunk_end_alt: Option<f64> = None;

    let flush = |chunks: &mut Vec<GradeChunk>,
                 dist: &mut f64,
                 dt: &mut i64,
                 start_alt: &mut Option<f64>,
                 end_alt: &mut Option<f64>| {
        if *dt > 0 && *dist > 0.0 {
            let grade_fraction = if *dist >= GRADE_CHUNK_TAIL_MIN_DISTANCE_M {
                match (*start_alt, *end_alt) {
                    (Some(a0), Some(a1)) if a0.is_finite() && a1.is_finite() => {
                        let dh = a1 - a0;
                        // 抑制气压计/GPS 阶跃跳变（每秒高程变化超 2.5 米视作噪点）。
                        if (dh.abs() / *dt as f64) <= 2.5 {
                            Some((dh / *dist).clamp(-0.35, 0.35))
                        } else {
                            None
                        }
                    }
                    _ => None,
                }
            } else {
                None
            };
            chunks.push(GradeChunk {
                dist_m: *dist,
                dt_s: *dt,
                grade_fraction,
            });
        }
        *dist = 0.0;
        *dt = 0;
        *start_alt = None;
        *end_alt = None;
    };

    for index in 0..samples.len() - 1 {
        let (left, right) = (&samples[index], &samples[index + 1]);
        let dt = right.offset_seconds - left.offset_seconds;
        let speeds_valid = matches!(
            (left.speed_mps, right.speed_mps),
            (Some(ls), Some(rs))
                if (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&ls)
                    && (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&rs)
        );
        if !(1..=MAX_SAMPLE_GAP_SECONDS).contains(&dt) || !speeds_valid {
            flush(
                &mut chunks,
                &mut chunk_dist,
                &mut chunk_dt,
                &mut chunk_start_alt,
                &mut chunk_end_alt,
            );
            continue;
        }
        let (Some(ls), Some(rs)) = (left.speed_mps, right.speed_mps) else {
            continue;
        };
        if chunk_dt == 0 {
            chunk_start_alt = smoothed[index];
        }
        chunk_dist += (ls + rs) * 0.5 * dt as f64;
        chunk_dt += dt;
        chunk_end_alt = smoothed[index + 1];
        if chunk_dist >= GRADE_CHUNK_MIN_DISTANCE_M {
            flush(
                &mut chunks,
                &mut chunk_dist,
                &mut chunk_dt,
                &mut chunk_start_alt,
                &mut chunk_end_alt,
            );
        }
    }
    flush(
        &mut chunks,
        &mut chunk_dist,
        &mut chunk_dt,
        &mut chunk_start_alt,
        &mut chunk_end_alt,
    );
    chunks
}

/// 逐块积分坡度等效速度，保证绕圈或折返坡道不会互相抵消。
fn integrated_gap_speed(samples: &[TrainingSample]) -> Option<f64> {
    let mut gap_distance = 0.0;
    let mut covered = 0i64;
    for chunk in grade_chunks(samples) {
        let factor = chunk.grade_fraction.map_or(1.0, minetti_grade_speed_factor);
        gap_distance += chunk.dist_m * factor;
        covered += chunk.dt_s;
    }
    (covered > 0).then_some(gap_distance / covered as f64)
}

/// 有步态采样时计算温和的生物力学经济性调节系数（0.975–1.015）；缺失步态数据时中性 1.0。
fn segment_economy_factor(samples: &[TrainingSample], mean_speed: f64) -> f64 {
    let mut vr_sum = 0.0;
    let mut vr_count = 0usize;
    let mut df_sum = 0.0;
    let mut df_count = 0usize;
    for sample in samples {
        let cadence = sample.cadence_spm.filter(|v| (120.0..=230.0).contains(v));
        if let (Some(cad), Some(vo)) = (
            cadence,
            sample
                .vertical_oscillation_mm
                .filter(|v| (20.0..=180.0).contains(v)),
        ) {
            let speed = sample.speed_mps.unwrap_or(mean_speed);
            let stride_mm = (speed * 60_000.0) / cad;
            if stride_mm > 300.0 {
                vr_sum += vo / stride_mm * 100.0;
                vr_count += 1;
            }
        }
        if let (Some(cad), Some(gct)) = (
            cadence,
            sample
                .ground_contact_ms
                .filter(|v| (110.0..=450.0).contains(v)),
        ) {
            // 双脚步频下完整步幅周期 = 2 × 单步时间。
            let stride_ms = 120_000.0 / cad;
            if stride_ms > 0.0 {
                df_sum += gct / stride_ms;
                df_count += 1;
            }
        }
    }
    let mut adjust = 0.0;
    if vr_count >= 5 {
        let mean_vr = vr_sum / vr_count as f64;
        // 理想垂直步幅比 <= 7.5%，过高 > 9.5% 说明上下弹跳能耗偏大。
        adjust += ((8.3 - mean_vr) * 0.006).clamp(-0.02, 0.012);
    }
    if df_count >= 5 {
        let mean_df = df_sum / df_count as f64;
        // 完整步幅周期下理想触地占比约 0.28–0.36；> 0.38 说明触地偏重。
        adjust += ((0.35 - mean_df) * 0.08).clamp(-0.015, 0.01);
    }
    (1.0 + adjust).clamp(0.975, 1.015)
}

fn weighted_abs_grade_pct(samples: &[TrainingSample]) -> f64 {
    let mut weighted = 0.0;
    let mut total_dist = 0.0;
    for chunk in grade_chunks(samples) {
        if chunk.dist_m < GRADE_CHUNK_TAIL_MIN_DISTANCE_M {
            continue;
        }
        total_dist += chunk.dist_m;
        if let Some(grade) = chunk.grade_fraction {
            weighted += (grade.abs() * 100.0).min(35.0) * chunk.dist_m;
        }
    }
    if total_dist > 0.0 {
        weighted / total_dist
    } else {
        0.0
    }
}

fn duration_seconds(samples: &[TrainingSample]) -> Option<i64> {
    let first = samples.first()?.offset_seconds;
    let last = samples.last()?.offset_seconds;
    (last > first).then_some(last - first)
}

fn integrated_distance(samples: &[TrainingSample]) -> Option<f64> {
    let mut distance = 0.0;
    let mut covered = 0i64;
    for pair in samples.windows(2) {
        let (left, right) = (&pair[0], &pair[1]);
        let dt = right.offset_seconds - left.offset_seconds;
        if dt <= 0 {
            continue;
        }
        if let (Some(left_speed), Some(right_speed)) = (left.speed_mps, right.speed_mps) {
            if (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&left_speed)
                && (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(&right_speed)
            {
                distance += (left_speed + right_speed) / 2.0 * dt as f64;
                covered += dt;
            }
        }
    }
    let duration = duration_seconds(samples)?;
    (covered as f64 >= duration as f64 * 0.8).then_some(distance)
}

fn mean_heart_rate(samples: &[TrainingSample]) -> Option<f64> {
    let mut weighted = 0.0;
    let mut covered = 0i64;
    for pair in samples.windows(2) {
        let (left, right) = (&pair[0], &pair[1]);
        let dt = right.offset_seconds - left.offset_seconds;
        if dt <= 0 {
            continue;
        }
        if let (Some(left_hr), Some(right_hr)) = (left.heart_rate, right.heart_rate) {
            if left_hr.is_finite() && right_hr.is_finite() && left_hr > 0.0 && right_hr > 0.0 {
                weighted += (left_hr + right_hr) / 2.0 * dt as f64;
                covered += dt;
            }
        }
    }
    let duration = duration_seconds(samples)?;
    if covered as f64 >= duration as f64 * 0.8 {
        Some(weighted / covered as f64)
    } else {
        let values: Vec<f64> = samples
            .iter()
            .filter_map(|sample| sample.heart_rate)
            .filter(|heart_rate| heart_rate.is_finite() && *heart_rate > 0.0)
            .collect();
        (!values.is_empty()).then(|| values.iter().sum::<f64>() / values.len() as f64)
    }
}

fn heart_rate_coverage(samples: &[TrainingSample]) -> f64 {
    let Some(duration) = duration_seconds(samples) else {
        return 0.0;
    };
    if duration <= 0 {
        return 0.0;
    }
    let mut covered = 0i64;
    for pair in samples.windows(2) {
        let dt = pair[1].offset_seconds - pair[0].offset_seconds;
        if dt <= 0 {
            continue;
        }
        if pair.iter().all(|sample| {
            sample
                .heart_rate
                .is_some_and(|hr| hr.is_finite() && hr > 0.0)
        }) {
            covered += dt;
        }
    }
    covered as f64 / duration as f64
}

/// 剔除前 5 分钟热身期心率爬升（剩余够长时），按首尾各 20% 的效率代价（Pa:HR = 心率 ÷ 速度）算解耦。
pub(super) fn cardiac_drift(samples: &[TrainingSample]) -> f64 {
    let first_offset = samples
        .first()
        .map(|sample| sample.offset_seconds)
        .unwrap_or(0);
    let slice = if first_offset < DRIFT_WARMUP_SKIP_SECONDS {
        let trim_start =
            samples.partition_point(|sample| sample.offset_seconds < DRIFT_WARMUP_SKIP_SECONDS);
        let trimmed = &samples[trim_start..];
        if duration_seconds(trimmed).is_some_and(|dur| dur >= DRIFT_POST_WARMUP_MIN_SECONDS) {
            trimmed
        } else {
            samples
        }
    } else {
        samples
    };
    let Some(duration) = duration_seconds(slice) else {
        return 0.0;
    };
    if duration <= 0 {
        return 0.0;
    }
    let edge = (duration as f64 * 0.2).round() as i64;
    let start = slice
        .first()
        .map(|sample| sample.offset_seconds)
        .unwrap_or(0);
    let (early_from, early_to) = (start, start + edge);
    let (late_from, late_to) = (start + duration - edge, start + duration);
    let window_mean = |from: i64, to: i64, extract: fn(&TrainingSample) -> Option<f64>| {
        let mut sum = 0.0;
        let mut count = 0usize;
        for sample in slice {
            if sample.offset_seconds >= from && sample.offset_seconds <= to {
                if let Some(value) = extract(sample) {
                    sum += value;
                    count += 1;
                }
            }
        }
        (count > 0).then(|| sum / count as f64)
    };
    let extract_hr =
        |sample: &TrainingSample| sample.heart_rate.filter(|hr| hr.is_finite() && *hr > 0.0);
    let extract_speed = |sample: &TrainingSample| {
        sample
            .speed_mps
            .filter(|speed| (MIN_SPEED_MPS..=MAX_SPEED_MPS).contains(speed))
    };

    let (Some(first_hr), Some(last_hr)) = (
        window_mean(early_from, early_to, extract_hr),
        window_mean(late_from, late_to, extract_hr),
    ) else {
        return 0.0;
    };
    if first_hr <= 0.0 {
        return 0.0;
    }
    match (
        window_mean(early_from, early_to, extract_speed),
        window_mean(late_from, late_to, extract_speed),
    ) {
        (Some(first_speed), Some(last_speed)) if first_speed > 0.0 && last_speed > 0.0 => {
            let first_cost = first_hr / first_speed;
            let last_cost = last_hr / last_speed;
            (last_cost - first_cost) / first_cost
        }
        _ => (last_hr - first_hr) / first_hr,
    }
}

fn coefficient_of_variation(values: &[f64]) -> Option<f64> {
    if values.len() < 2 {
        return None;
    }
    let mean = values.iter().sum::<f64>() / values.len() as f64;
    if !mean.is_finite() || mean.abs() < f64::EPSILON {
        return None;
    }
    let variance = values
        .iter()
        .map(|value| (value - mean).powi(2))
        .sum::<f64>()
        / (values.len() - 1) as f64;
    Some(variance.sqrt() / mean)
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}
