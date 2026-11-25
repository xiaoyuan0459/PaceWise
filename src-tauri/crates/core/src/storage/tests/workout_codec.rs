use super::*;

use crate::storage::workout_codec::{self, fields};

fn same_f64(left: Option<f64>, right: Option<f64>) -> bool {
    match (left, right) {
        (None, None) => true,
        (Some(left), Some(right)) => left.to_bits() == right.to_bits(),
        _ => false,
    }
}

#[test]
fn samples_roundtrip_preserves_every_field_bit_for_bit() {
    let base = ts();
    let samples = vec![
        sample_at(base),
        WorkoutSample {
            timestamp: base + chrono::Duration::seconds(1),
            heart_rate: Some(142),
            speed: Some(2.5),
            pace: Some(0.4),
            cadence: Some(172.0),
            stride_cm: Some(116.5),
            altitude_m: Some(-0.0),
            power_watts: Some(250.0),
            ground_contact_ms: Some(263.0),
            vertical_oscillation_mm: Some(88.0),
            vertical_ratio_pct: Some(8.7),
            equivalent_pace_s_per_km: Some(355.0),
            distance_m: Some(12.5),
        },
        // 同一秒两个点、以及乱序的时刻：时间列不能假设严格递增。
        WorkoutSample {
            timestamp: base,
            heart_rate: Some(150),
            ..Default::default()
        },
        WorkoutSample {
            timestamp: base - chrono::Duration::seconds(1),
            speed: Some(f64::MAX),
            altitude_m: Some(f64::from_bits(0x7ff8_0000_0000_0001)),
            ..Default::default()
        },
        WorkoutSample {
            timestamp: base + chrono::Duration::seconds(2),
            distance_m: Some(f64::MIN_POSITIVE),
            power_watts: Some(-1.25),
            ..Default::default()
        },
    ];
    let payload = workout_codec::encode_samples(&samples).unwrap();
    let (codec, blob, _) = workout_codec::pack(payload, Vec::new()).unwrap();
    let decoded = workout_codec::decode_samples(&blob, codec, samples.len() as i64).unwrap();
    assert_eq!(decoded.len(), samples.len());
    for (left, right) in decoded.iter().zip(&samples) {
        assert_eq!(left.timestamp, right.timestamp);
        assert_eq!(left.heart_rate, right.heart_rate);
        assert!(same_f64(left.speed, right.speed), "speed");
        assert!(same_f64(left.pace, right.pace), "pace");
        assert!(same_f64(left.cadence, right.cadence), "cadence");
        assert!(same_f64(left.stride_cm, right.stride_cm), "stride");
        assert!(same_f64(left.altitude_m, right.altitude_m), "altitude");
        assert!(same_f64(left.power_watts, right.power_watts), "power");
        assert!(
            same_f64(left.ground_contact_ms, right.ground_contact_ms),
            "ground contact"
        );
        assert!(
            same_f64(left.vertical_oscillation_mm, right.vertical_oscillation_mm),
            "vertical oscillation"
        );
        assert!(
            same_f64(left.vertical_ratio_pct, right.vertical_ratio_pct),
            "vertical ratio"
        );
        assert!(
            same_f64(
                left.equivalent_pace_s_per_km,
                right.equivalent_pace_s_per_km
            ),
            "equivalent pace"
        );
        assert!(same_f64(left.distance_m, right.distance_m), "distance");
    }
}

#[test]
fn route_roundtrip_preserves_coordinates_and_segment_starts() {
    let base = ts();
    let mut segment = route_at(base, 31.0, 121.0);
    segment.segment_start = true;
    let points = vec![
        segment,
        RoutePoint {
            segment_start: false,
            timestamp: base + chrono::Duration::seconds(1),
            latitude: -0.0,
            longitude: 1e-300,
            altitude_m: Some(12.25),
        },
        RoutePoint {
            segment_start: true,
            timestamp: base + chrono::Duration::seconds(2),
            latitude: 31.000_000_1,
            longitude: 121.000_000_1,
            altitude_m: None,
        },
    ];
    let payload = workout_codec::encode_route(&points).unwrap();
    let (codec, _, blob) = workout_codec::pack(Vec::new(), payload).unwrap();
    let decoded = workout_codec::decode_route(&blob, codec, points.len() as i64).unwrap();
    assert_eq!(decoded.len(), points.len());
    for (left, right) in decoded.iter().zip(&points) {
        assert_eq!(left.timestamp, right.timestamp);
        assert_eq!(left.segment_start, right.segment_start);
        assert_eq!(left.latitude.to_bits(), right.latitude.to_bits());
        assert_eq!(left.longitude.to_bits(), right.longitude.to_bits());
        assert!(same_f64(left.altitude_m, right.altitude_m));
    }
}

#[test]
fn empty_series_roundtrips_without_a_blob() {
    let payload = workout_codec::encode_samples(&[]).unwrap();
    let (codec, blob, _) = workout_codec::pack(payload, Vec::new()).unwrap();
    assert!(workout_codec::decode_samples(&blob, codec, 0)
        .unwrap()
        .is_empty());
    assert!(
        workout_codec::decode_samples(&[], 0, 0).unwrap().is_empty(),
        "空序列允许空的 blob"
    );
}

#[test]
fn truncated_or_mismatched_blobs_return_errors_instead_of_panicking() {
    let samples: Vec<_> = (0..64)
        .map(|second| WorkoutSample {
            timestamp: ts() + chrono::Duration::seconds(second),
            heart_rate: Some(120 + second as i32 % 20),
            speed: Some(3.0 + second as f64 * 0.01),
            ..Default::default()
        })
        .collect();
    let payload = workout_codec::encode_samples(&samples).unwrap();
    let (codec, blob, _) = workout_codec::pack(payload, Vec::new()).unwrap();
    let truncated = &blob[..blob.len() / 2];
    assert!(workout_codec::decode_samples(truncated, codec, samples.len() as i64).is_err());
    assert!(
        workout_codec::decode_samples(&blob, codec, samples.len() as i64 - 1).is_err(),
        "行内点数与容器头不一致必须报错"
    );
    assert!(workout_codec::decode_samples(&blob, 99, samples.len() as i64).is_err());
    assert!(workout_codec::decode_samples(&[0u8; 8], 0, 1).is_err());
}

#[test]
fn streaming_decode_only_materialises_requested_columns() {
    let samples: Vec<_> = (0..2048)
        .map(|second| WorkoutSample {
            timestamp: ts() + chrono::Duration::seconds(second),
            heart_rate: Some(100 + second as i32 % 50),
            speed: Some(3.0),
            distance_m: Some(second as f64 * 3.0),
            ..Default::default()
        })
        .collect();
    let payload = workout_codec::encode_samples(&samples).unwrap();
    let (codec, blob, _) = workout_codec::pack(payload, Vec::new()).unwrap();
    let mut seen = 0usize;
    workout_codec::for_each_sample(
        &blob,
        codec,
        samples.len() as i64,
        fields::HEART_RATE,
        |sample| {
            assert!(sample.speed.is_none(), "没请求的列不该解码");
            assert!(sample.distance_m.is_none(), "没请求的列不该解码");
            assert_eq!(sample.heart_rate, samples[seen].heart_rate);
            seen += 1;
            Ok(())
        },
    )
    .unwrap();
    assert_eq!(seen, samples.len());
}

/// 48 小时逐秒：编码后远小于原始行，解码仍然是逐点还原。
#[test]
fn a_48_hour_series_roundtrips() {
    let count = 48 * 60 * 60i64;
    let base = ts();
    let samples: Vec<_> = (0..count)
        .map(|second| WorkoutSample {
            timestamp: base + chrono::Duration::seconds(second),
            heart_rate: Some(120 + (second % 40) as i32),
            speed: Some(3.0),
            altitude_m: Some(10.0),
            ..Default::default()
        })
        .collect();
    let payload = workout_codec::encode_samples(&samples).unwrap();
    assert!(
        payload.len() < samples.len() * 8,
        "编码后应当显著小于逐点结构"
    );
    let (codec, blob, _) = workout_codec::pack(payload, Vec::new()).unwrap();
    assert_eq!(codec, 1, "重复度高的序列应当压缩");
    assert!(blob.len() < count as usize, "压缩后每点不到 1 字节");
    let mut seen = 0usize;
    workout_codec::for_each_sample(&blob, codec, count, fields::HEART_RATE, |sample| {
        assert_eq!(sample.timestamp, samples[seen].timestamp);
        assert_eq!(sample.heart_rate, samples[seen].heart_rate);
        seen += 1;
        Ok(())
    })
    .unwrap();
    assert_eq!(seen, count as usize);
}
