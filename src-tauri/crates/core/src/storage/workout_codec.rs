//! 运动逐点序列的二进制编码（v57）。
//!
//! 旧库把一秒一个点拆成 `workout_samples` / `route_points` 的行，一年的运动
//! 就是几百万行，每行都带一份 RFC3339 文本。这里换成每条运动一行、列式分块
//! 编码的 blob：时间只存与上一秒的差，浮点列能整数定点就定点，其余按原始
//! 8 字节保存——全部无损，编码器逐位校验，不合格的列退回 f64。
//!
//! 解码按 1024 个点一块，块内列式、块间流式：只需要心率的调用方不会把
//! 速度、功率、轨迹一起展开，峰值内存与运动总点数无关。

use std::io::{Read, Write};

use chrono::{DateTime, Utc};
use flate2::read::ZlibDecoder;
use flate2::write::ZlibEncoder;
use flate2::Compression;

use crate::decoder::{RoutePoint, WorkoutSample};
use crate::models::error::{Result, ZeppBridgeError};

/// 容器头：magic + 格式 + 种类 + 标志 + 点数 + 起始时刻。
const MAGIC: [u8; 4] = *b"ZBS1";
const FORMAT: u8 = 1;

const KIND_SAMPLES: u8 = 0;
const KIND_ROUTE: u8 = 1;

/// 所有相邻差都是 1 秒，时间列整个省略。
const FLAG_REGULAR: u8 = 0b0000_0001;
/// 时间戳乱序，改存相对最小值的无符号偏移。
const FLAG_ABSOLUTE: u8 = 0b0000_0010;
const KNOWN_FLAGS: u8 = FLAG_REGULAR | FLAG_ABSOLUTE;

/// 块大小。解码时一块的列缓冲就是这里的两倍左右，与总点数无关。
const BLOCK: usize = 1024;

/// 单条运动最多接受的点数。48 小时逐秒是 172800，7 天逐秒留足余量。
const MAX_SEQUENCE_SAMPLES: usize = 1_000_000;

/// 压缩后的 blob 上限。超过就按坏数据拒绝，避免一次 `Vec` 分配吃掉内存。
pub(super) const MAX_BLOB_BYTES: usize = 64 * 1024 * 1024;

/// 解压输出的上限。逐块消费，但坏数据可能解出无穷流。
const MAX_DECODED_BYTES: u64 = 512 * 1024 * 1024;

/// 单块单列的字节上限。1024 个点即使全是 f64 也远小于它。
const MAX_COLUMN_BYTES: usize = BLOCK * 16 + 1024;

const MAX_TIMESTAMP_BYTES: usize = BLOCK * 10 + 1024;

const MAX_SCALE: i32 = 6;

const COLUMN_NONE: u8 = 0;
const COLUMN_RAW: u8 = 1;
const COLUMN_FIXED: u8 = 2;
const COLUMN_CONSTANT: u8 = 3;

/// 解码时按需取列的位掩码。
pub(crate) mod fields {
    pub const HEART_RATE: u32 = 1 << 0;
    pub const SPEED: u32 = 1 << 1;
    pub const PACE: u32 = 1 << 2;
    pub const CADENCE: u32 = 1 << 3;
    pub const STRIDE: u32 = 1 << 4;
    pub const ALTITUDE: u32 = 1 << 5;
    pub const POWER: u32 = 1 << 6;
    pub const GROUND_CONTACT: u32 = 1 << 7;
    pub const VERTICAL_OSCILLATION: u32 = 1 << 8;
    pub const VERTICAL_RATIO: u32 = 1 << 9;
    pub const EQUIVALENT_PACE: u32 = 1 << 10;
    pub const DISTANCE: u32 = 1 << 11;
    pub const ALL: u32 = (1 << 12) - 1;
}

/// 0 = 原始 payload，1 = zlib(payload)。
///
/// 样本与轨迹共用这一个标志：`workout_series` 一行里两段 blob 要么都压缩，
/// 要么都保持原样，压缩后总长更小才选 1。
pub(super) type Codec = i64;

fn invalid(detail: impl Into<String>) -> ZeppBridgeError {
    ZeppBridgeError::DataUnavailable(format!("运动序列数据损坏：{}", detail.into()))
}

pub(super) fn encode_samples(samples: &[WorkoutSample]) -> Result<Vec<u8>> {
    if samples.len() > MAX_SEQUENCE_SAMPLES {
        return Err(invalid(format!("样本数 {} 超过上限", samples.len())));
    }
    let timestamps: Vec<i64> = samples
        .iter()
        .map(|sample| sample.timestamp.timestamp())
        .collect();
    let (flags, base) = timestamp_plan(&timestamps);
    let mut payload = Vec::with_capacity(samples.len() * 6 + 64);
    write_header(&mut payload, KIND_SAMPLES, flags, timestamps.len(), base);
    let mut previous = base;
    for (index, block) in samples.chunks(BLOCK).enumerate() {
        let start = index * BLOCK;
        write_block_timestamps(
            &mut payload,
            &timestamps[start..start + block.len()],
            flags,
            base,
            &mut previous,
        );
        write_i32_column(
            &mut payload,
            &block
                .iter()
                .map(|sample| sample.heart_rate)
                .collect::<Vec<_>>(),
        );
        write_f64_column(&mut payload, &column(block, |s| s.speed));
        write_f64_column(&mut payload, &column(block, |s| s.pace));
        write_f64_column(&mut payload, &column(block, |s| s.cadence));
        write_f64_column(&mut payload, &column(block, |s| s.stride_cm));
        write_f64_column(&mut payload, &column(block, |s| s.altitude_m));
        write_f64_column(&mut payload, &column(block, |s| s.power_watts));
        write_f64_column(&mut payload, &column(block, |s| s.ground_contact_ms));
        write_f64_column(&mut payload, &column(block, |s| s.vertical_oscillation_mm));
        write_f64_column(&mut payload, &column(block, |s| s.vertical_ratio_pct));
        write_f64_column(&mut payload, &column(block, |s| s.equivalent_pace_s_per_km));
        write_f64_column(&mut payload, &column(block, |s| s.distance_m));
    }
    Ok(payload)
}

pub(super) fn encode_route(points: &[RoutePoint]) -> Result<Vec<u8>> {
    if points.len() > MAX_SEQUENCE_SAMPLES {
        return Err(invalid(format!("轨迹点数 {} 超过上限", points.len())));
    }
    let timestamps: Vec<i64> = points
        .iter()
        .map(|point| point.timestamp.timestamp())
        .collect();
    let (flags, base) = timestamp_plan(&timestamps);
    let mut payload = Vec::with_capacity(points.len() * 20 + 64);
    write_header(&mut payload, KIND_ROUTE, flags, timestamps.len(), base);
    let mut previous = base;
    for (index, block) in points.chunks(BLOCK).enumerate() {
        let start = index * BLOCK;
        write_block_timestamps(
            &mut payload,
            &timestamps[start..start + block.len()],
            flags,
            base,
            &mut previous,
        );
        write_f64_column(
            &mut payload,
            &block
                .iter()
                .map(|point| Some(point.latitude))
                .collect::<Vec<_>>(),
        );
        write_f64_column(
            &mut payload,
            &block
                .iter()
                .map(|point| Some(point.longitude))
                .collect::<Vec<_>>(),
        );
        write_f64_column(&mut payload, &column(block, |point| point.altitude_m));
        write_flag_column(
            &mut payload,
            &block
                .iter()
                .map(|point| point.segment_start)
                .collect::<Vec<_>>(),
        );
    }
    Ok(payload)
}

/// 两段 payload 一起决定压缩：压缩后总长更小才启用 zlib。
pub(super) fn pack(samples: Vec<u8>, route: Vec<u8>) -> Result<(Codec, Vec<u8>, Vec<u8>)> {
    let compressed_samples = deflate(&samples)?;
    let compressed_route = deflate(&route)?;
    if compressed_samples.len() + compressed_route.len() < samples.len() + route.len() {
        Ok((1, compressed_samples, compressed_route))
    } else {
        Ok((0, samples, route))
    }
}

pub(super) const FORMAT_VERSION: i64 = FORMAT as i64;

fn deflate(payload: &[u8]) -> Result<Vec<u8>> {
    if payload.is_empty() {
        return Ok(Vec::new());
    }
    let mut encoder = ZlibEncoder::new(Vec::new(), Compression::default());
    encoder.write_all(payload)?;
    Ok(encoder.finish()?)
}

fn column<T>(block: &[T], pick: impl Fn(&T) -> Option<f64>) -> Vec<Option<f64>> {
    block.iter().map(pick).collect()
}

fn timestamp_plan(timestamps: &[i64]) -> (u8, i64) {
    let Some(&first) = timestamps.first() else {
        return (0, 0);
    };
    let regular = timestamps
        .iter()
        .enumerate()
        .all(|(index, value)| first.checked_add(index as i64) == Some(*value));
    if regular {
        return (FLAG_REGULAR, first);
    }
    let sorted = timestamps.windows(2).all(|pair| pair[1] >= pair[0]);
    if sorted {
        (0, first)
    } else {
        (FLAG_ABSOLUTE, *timestamps.iter().min().unwrap_or(&first))
    }
}

fn write_header(out: &mut Vec<u8>, kind: u8, flags: u8, count: usize, base: i64) {
    out.extend_from_slice(&MAGIC);
    out.push(FORMAT);
    out.push(kind);
    out.push(flags);
    out.extend_from_slice(&(count as u32).to_le_bytes());
    out.extend_from_slice(&base.to_le_bytes());
}

fn write_block_timestamps(
    out: &mut Vec<u8>,
    block: &[i64],
    flags: u8,
    base: i64,
    previous: &mut i64,
) {
    if flags & FLAG_REGULAR != 0 {
        return;
    }
    let mut payload = Vec::with_capacity(block.len() * 3);
    if flags & FLAG_ABSOLUTE != 0 {
        for timestamp in block {
            write_varint(&mut payload, timestamp.saturating_sub(base) as u64);
        }
    } else {
        for timestamp in block {
            write_varint(&mut payload, timestamp.saturating_sub(*previous) as u64);
            *previous = *timestamp;
        }
    }
    out.extend_from_slice(&(payload.len() as u32).to_le_bytes());
    out.extend_from_slice(&payload);
}

fn presence_bitmap(present: impl Iterator<Item = bool>, count: usize) -> Vec<u8> {
    let mut bitmap = vec![0u8; count.div_ceil(8)];
    for (index, value) in present.enumerate() {
        if value {
            bitmap[index / 8] |= 1 << (index % 8);
        }
    }
    bitmap
}

fn write_column(out: &mut Vec<u8>, mode: u8, payload: &[u8]) {
    out.push(mode);
    out.extend_from_slice(&(payload.len() as u32).to_le_bytes());
    out.extend_from_slice(payload);
}

fn write_f64_column(out: &mut Vec<u8>, values: &[Option<f64>]) {
    let present: Vec<f64> = values.iter().filter_map(|value| *value).collect();
    if present.is_empty() {
        write_column(out, COLUMN_NONE, &[]);
        return;
    }
    let bitmap = presence_bitmap(values.iter().map(Option::is_some), values.len());
    if present
        .windows(2)
        .all(|pair| pair[0].to_bits() == pair[1].to_bits())
    {
        let mut payload = bitmap;
        payload.extend_from_slice(&present[0].to_le_bytes());
        write_column(out, COLUMN_CONSTANT, &payload);
        return;
    }
    for scale in 0..=MAX_SCALE {
        let factor = 10f64.powi(scale);
        let mut encoded = Vec::with_capacity(present.len() * 2);
        let mut lossless = true;
        for value in &present {
            let scaled = value * factor;
            if !scaled.is_finite() || scaled.abs() > 9.0e18 {
                lossless = false;
                break;
            }
            let rounded = scaled.round();
            if (rounded / factor).to_bits() != value.to_bits() {
                lossless = false;
                break;
            }
            write_zigzag(&mut encoded, rounded as i64);
        }
        if lossless {
            let mut payload = bitmap;
            payload.push(scale as u8);
            payload.extend_from_slice(&encoded);
            write_column(out, COLUMN_FIXED, &payload);
            return;
        }
    }
    let mut payload = bitmap;
    for value in &present {
        payload.extend_from_slice(&value.to_le_bytes());
    }
    write_column(out, COLUMN_RAW, &payload);
}

fn write_i32_column(out: &mut Vec<u8>, values: &[Option<i32>]) {
    let present: Vec<i32> = values.iter().filter_map(|value| *value).collect();
    if present.is_empty() {
        write_column(out, COLUMN_NONE, &[]);
        return;
    }
    let bitmap = presence_bitmap(values.iter().map(Option::is_some), values.len());
    if present.windows(2).all(|pair| pair[0] == pair[1]) {
        let mut payload = bitmap;
        write_zigzag(&mut payload, i64::from(present[0]));
        write_column(out, COLUMN_CONSTANT, &payload);
        return;
    }
    let mut payload = bitmap;
    for value in &present {
        write_zigzag(&mut payload, i64::from(*value));
    }
    write_column(out, COLUMN_RAW, &payload);
}

fn write_flag_column(out: &mut Vec<u8>, values: &[bool]) {
    let bitmap = presence_bitmap(values.iter().copied(), values.len());
    out.extend_from_slice(&(bitmap.len() as u32).to_le_bytes());
    out.extend_from_slice(&bitmap);
}

fn write_varint(out: &mut Vec<u8>, mut value: u64) {
    loop {
        let byte = (value & 0x7f) as u8;
        value >>= 7;
        if value == 0 {
            out.push(byte);
            return;
        }
        out.push(byte | 0x80);
    }
}

fn write_zigzag(out: &mut Vec<u8>, value: i64) {
    write_varint(out, ((value << 1) ^ (value >> 63)) as u64);
}

// ---------------------------------------------------------------------------
// 解码
// ---------------------------------------------------------------------------

struct Header {
    flags: u8,
    count: usize,
    base: i64,
}

/// 解压输出计数。块式读取本身不攒大缓冲，这里只挡坏数据解出的无底洞。
struct LimitedReader<R> {
    inner: R,
    remaining: u64,
}

impl<R: Read> Read for LimitedReader<R> {
    fn read(&mut self, buffer: &mut [u8]) -> std::io::Result<usize> {
        if self.remaining == 0 {
            return Ok(0);
        }
        let limit = buffer.len().min(self.remaining as usize);
        let read = self.inner.read(&mut buffer[..limit])?;
        self.remaining -= read as u64;
        Ok(read)
    }
}

fn open_reader<'a>(blob: &'a [u8], codec: i64) -> Result<Box<dyn Read + 'a>> {
    if blob.len() > MAX_BLOB_BYTES {
        return Err(invalid(format!("压缩 blob 有 {} 字节", blob.len())));
    }
    let reader: Box<dyn Read + 'a> = match codec {
        0 => Box::new(std::io::Cursor::new(blob)),
        1 => Box::new(ZlibDecoder::new(blob)),
        other => return Err(invalid(format!("未知的压缩格式 {other}"))),
    };
    Ok(Box::new(LimitedReader {
        inner: reader,
        remaining: MAX_DECODED_BYTES,
    }))
}

fn read_exact_bytes(reader: &mut dyn Read, buffer: &mut [u8]) -> Result<()> {
    reader
        .read_exact(buffer)
        .map_err(|error| ZeppBridgeError::DataUnavailable(format!("运动序列解码失败：{error}")))
}

fn read_u8(reader: &mut dyn Read) -> Result<u8> {
    let mut byte = [0u8; 1];
    read_exact_bytes(reader, &mut byte)?;
    Ok(byte[0])
}

fn read_u32(reader: &mut dyn Read) -> Result<u32> {
    let mut bytes = [0u8; 4];
    read_exact_bytes(reader, &mut bytes)?;
    Ok(u32::from_le_bytes(bytes))
}

fn read_i64(reader: &mut dyn Read) -> Result<i64> {
    let mut bytes = [0u8; 8];
    read_exact_bytes(reader, &mut bytes)?;
    Ok(i64::from_le_bytes(bytes))
}

fn skip_exact(reader: &mut dyn Read, mut bytes: usize) -> Result<()> {
    let mut buffer = [0u8; 4096];
    while bytes > 0 {
        let chunk = bytes.min(buffer.len());
        read_exact_bytes(reader, &mut buffer[..chunk])?;
        bytes -= chunk;
    }
    Ok(())
}

fn read_header(reader: &mut dyn Read, kind: u8, expected_count: i64) -> Result<Header> {
    let mut magic = [0u8; 4];
    read_exact_bytes(reader, &mut magic)?;
    if magic != MAGIC {
        return Err(invalid("容器标识不匹配"));
    }
    let format = read_u8(reader)?;
    if format != FORMAT {
        return Err(invalid(format!("不支持的格式版本 {format}")));
    }
    let actual_kind = read_u8(reader)?;
    if actual_kind != kind {
        return Err(invalid(format!("列类型不匹配（{actual_kind}）")));
    }
    let flags = read_u8(reader)?;
    if flags & !KNOWN_FLAGS != 0 {
        return Err(invalid(format!("未知标志 {flags}")));
    }
    let count = read_u32(reader)? as usize;
    if count > MAX_SEQUENCE_SAMPLES {
        return Err(invalid(format!("点数 {count} 超过上限")));
    }
    if count as i64 != expected_count {
        return Err(invalid(format!(
            "点数与行内计数不一致（{count} / {expected_count}）"
        )));
    }
    let base = read_i64(reader)?;
    Ok(Header { flags, count, base })
}

fn read_payload(reader: &mut dyn Read, max: usize) -> Result<Vec<u8>> {
    let length = read_u32(reader)? as usize;
    if length > max {
        return Err(invalid(format!("列长度 {length} 超过上限")));
    }
    let mut payload = vec![0u8; length];
    read_exact_bytes(reader, &mut payload)?;
    Ok(payload)
}

fn read_block_timestamps(
    reader: &mut dyn Read,
    count: usize,
    offset: usize,
    flags: u8,
    base: i64,
    previous: &mut i64,
) -> Result<Vec<i64>> {
    if flags & FLAG_REGULAR != 0 {
        return (0..count)
            .map(|index| {
                base.checked_add((offset + index) as i64)
                    .ok_or_else(|| invalid("时间戳溢出"))
            })
            .collect();
    }
    let payload = read_payload(reader, MAX_TIMESTAMP_BYTES)?;
    let mut cursor = Cursor::new(&payload);
    let mut timestamps = Vec::with_capacity(count);
    if flags & FLAG_ABSOLUTE != 0 {
        for _ in 0..count {
            let offset = cursor.varint()?;
            let timestamp = base
                .checked_add(offset as i64)
                .ok_or_else(|| invalid("时间戳溢出"))?;
            timestamps.push(timestamp);
        }
    } else {
        for _ in 0..count {
            let delta = cursor.varint()?;
            *previous = previous
                .checked_add(delta as i64)
                .ok_or_else(|| invalid("时间戳溢出"))?;
            timestamps.push(*previous);
        }
    }
    cursor.finish()?;
    Ok(timestamps)
}

struct Cursor<'a> {
    bytes: &'a [u8],
    position: usize,
}

impl<'a> Cursor<'a> {
    fn new(bytes: &'a [u8]) -> Self {
        Self { bytes, position: 0 }
    }

    fn take(&mut self, length: usize) -> Result<&'a [u8]> {
        let end = self
            .position
            .checked_add(length)
            .filter(|end| *end <= self.bytes.len())
            .ok_or_else(|| invalid("列数据被截断"))?;
        let slice = &self.bytes[self.position..end];
        self.position = end;
        Ok(slice)
    }

    fn u8(&mut self) -> Result<u8> {
        Ok(self.take(1)?[0])
    }

    fn varint(&mut self) -> Result<u64> {
        let mut value = 0u64;
        for shift in 0..10 {
            let byte = self.u8()?;
            value |= u64::from(byte & 0x7f) << (shift * 7);
            if byte & 0x80 == 0 {
                return Ok(value);
            }
        }
        Err(invalid("变长整数过长"))
    }

    fn zigzag(&mut self) -> Result<i64> {
        let raw = self.varint()?;
        Ok(((raw >> 1) as i64) ^ -((raw & 1) as i64))
    }

    fn finish(&self) -> Result<()> {
        if self.position == self.bytes.len() {
            Ok(())
        } else {
            Err(invalid("列尾部有多余字节"))
        }
    }
}

/// 读取一个列头。不需要的列只读长度并跳过，内容不进内存。
fn read_column(reader: &mut dyn Read, needed: bool) -> Result<Option<(u8, Vec<u8>)>> {
    let mode = read_u8(reader)?;
    if mode > COLUMN_CONSTANT {
        return Err(invalid(format!("未知的列模式 {mode}")));
    }
    let length = read_u32(reader)? as usize;
    if length > MAX_COLUMN_BYTES {
        return Err(invalid(format!("列长度 {length} 超过上限")));
    }
    if !needed {
        skip_exact(reader, length)?;
        return Ok(None);
    }
    let mut payload = vec![0u8; length];
    read_exact_bytes(reader, &mut payload)?;
    Ok(Some((mode, payload)))
}

fn presence(cursor: &mut Cursor<'_>, count: usize) -> Result<Vec<bool>> {
    let bitmap = cursor.take(count.div_ceil(8))?;
    Ok((0..count)
        .map(|index| bitmap[index / 8] & (1 << (index % 8)) != 0)
        .collect())
}

fn read_f64_column(
    reader: &mut dyn Read,
    count: usize,
    needed: bool,
) -> Result<Option<Vec<Option<f64>>>> {
    let Some((mode, payload)) = read_column(reader, needed)? else {
        return Ok(None);
    };
    if mode == COLUMN_NONE {
        if !payload.is_empty() {
            return Err(invalid("空列带着数据"));
        }
        return Ok(Some(vec![None; count]));
    }
    let mut cursor = Cursor::new(&payload);
    let present = presence(&mut cursor, count)?;
    let present_count = present.iter().filter(|value| **value).count();
    let mut values = Vec::with_capacity(present_count);
    match mode {
        COLUMN_RAW => {
            for _ in 0..present_count {
                let bytes: [u8; 8] = cursor.take(8)?.try_into().expect("8 字节");
                values.push(f64::from_le_bytes(bytes));
            }
        }
        COLUMN_FIXED => {
            let scale = cursor.u8()?;
            if i32::from(scale) > MAX_SCALE {
                return Err(invalid(format!("定点小数位数 {scale} 超过上限")));
            }
            let factor = 10f64.powi(i32::from(scale));
            for _ in 0..present_count {
                values.push(cursor.zigzag()? as f64 / factor);
            }
        }
        COLUMN_CONSTANT => {
            let bytes: [u8; 8] = cursor.take(8)?.try_into().expect("8 字节");
            let value = f64::from_le_bytes(bytes);
            values.extend(std::iter::repeat_n(value, present_count));
        }
        _ => return Err(invalid("未知的列模式")),
    }
    cursor.finish()?;
    let mut iterator = values.into_iter();
    Ok(Some(
        present
            .into_iter()
            .map(|flag| if flag { iterator.next() } else { None })
            .collect(),
    ))
}

fn read_i32_column(
    reader: &mut dyn Read,
    count: usize,
    needed: bool,
) -> Result<Option<Vec<Option<i32>>>> {
    let Some((mode, payload)) = read_column(reader, needed)? else {
        return Ok(None);
    };
    if mode == COLUMN_NONE {
        if !payload.is_empty() {
            return Err(invalid("空列带着数据"));
        }
        return Ok(Some(vec![None; count]));
    }
    if mode == COLUMN_FIXED {
        return Err(invalid("整数列不支持定点模式"));
    }
    let mut cursor = Cursor::new(&payload);
    let present = presence(&mut cursor, count)?;
    let present_count = present.iter().filter(|value| **value).count();
    let mut values = Vec::with_capacity(present_count);
    if mode == COLUMN_RAW {
        for _ in 0..present_count {
            let value = cursor.zigzag()?;
            values.push(i32::try_from(value).map_err(|_| invalid("心率超出范围"))?);
        }
    } else {
        let value = cursor.zigzag()?;
        let value = i32::try_from(value).map_err(|_| invalid("心率超出范围"))?;
        values.extend(std::iter::repeat_n(value, present_count));
    }
    cursor.finish()?;
    let mut iterator = values.into_iter();
    Ok(Some(
        present
            .into_iter()
            .map(|flag| if flag { iterator.next() } else { None })
            .collect(),
    ))
}

fn read_flag_column(reader: &mut dyn Read, count: usize, needed: bool) -> Result<Vec<bool>> {
    let length = read_u32(reader)? as usize;
    if length > MAX_COLUMN_BYTES {
        return Err(invalid(format!("列长度 {length} 超过上限")));
    }
    let expected = count.div_ceil(8);
    if length != expected {
        return Err(invalid(format!(
            "标志位长度不一致（{length} / {expected}）"
        )));
    }
    if !needed {
        skip_exact(reader, length)?;
        return Ok(vec![false; count]);
    }
    let mut payload = vec![0u8; length];
    read_exact_bytes(reader, &mut payload)?;
    Ok((0..count)
        .map(|index| payload[index / 8] & (1 << (index % 8)) != 0)
        .collect())
}

fn timestamp_at(epoch_seconds: i64) -> Result<DateTime<Utc>> {
    DateTime::from_timestamp(epoch_seconds, 0).ok_or_else(|| invalid("时间戳超出范围"))
}

/// 逐条产出样本，块内列式、块间流式。`wanted` 之外的列只跳过不解析。
pub(super) fn for_each_sample<F>(
    blob: &[u8],
    codec: i64,
    expected_count: i64,
    wanted: u32,
    mut visit: F,
) -> Result<()>
where
    F: FnMut(WorkoutSample) -> Result<()>,
{
    if expected_count <= 0 {
        return Ok(());
    }
    let mut reader = open_reader(blob, codec)?;
    let header = read_header(&mut *reader, KIND_SAMPLES, expected_count)?;
    let mut previous = header.base;
    let mut emitted = 0usize;
    while emitted < header.count {
        let count = BLOCK.min(header.count - emitted);
        let timestamps = read_block_timestamps(
            &mut *reader,
            count,
            emitted,
            header.flags,
            header.base,
            &mut previous,
        )?;
        let heart_rate = read_i32_column(&mut *reader, count, wanted & fields::HEART_RATE != 0)?;
        let speed = read_f64_column(&mut *reader, count, wanted & fields::SPEED != 0)?;
        let pace = read_f64_column(&mut *reader, count, wanted & fields::PACE != 0)?;
        let cadence = read_f64_column(&mut *reader, count, wanted & fields::CADENCE != 0)?;
        let stride = read_f64_column(&mut *reader, count, wanted & fields::STRIDE != 0)?;
        let altitude = read_f64_column(&mut *reader, count, wanted & fields::ALTITUDE != 0)?;
        let power = read_f64_column(&mut *reader, count, wanted & fields::POWER != 0)?;
        let ground_contact =
            read_f64_column(&mut *reader, count, wanted & fields::GROUND_CONTACT != 0)?;
        let vertical_oscillation = read_f64_column(
            &mut *reader,
            count,
            wanted & fields::VERTICAL_OSCILLATION != 0,
        )?;
        let vertical_ratio =
            read_f64_column(&mut *reader, count, wanted & fields::VERTICAL_RATIO != 0)?;
        let equivalent_pace =
            read_f64_column(&mut *reader, count, wanted & fields::EQUIVALENT_PACE != 0)?;
        let distance = read_f64_column(&mut *reader, count, wanted & fields::DISTANCE != 0)?;
        for index in 0..count {
            visit(WorkoutSample {
                timestamp: timestamp_at(timestamps[index])?,
                heart_rate: heart_rate.as_ref().and_then(|column| column[index]),
                speed: speed.as_ref().and_then(|column| column[index]),
                pace: pace.as_ref().and_then(|column| column[index]),
                cadence: cadence.as_ref().and_then(|column| column[index]),
                stride_cm: stride.as_ref().and_then(|column| column[index]),
                altitude_m: altitude.as_ref().and_then(|column| column[index]),
                power_watts: power.as_ref().and_then(|column| column[index]),
                ground_contact_ms: ground_contact.as_ref().and_then(|column| column[index]),
                vertical_oscillation_mm: vertical_oscillation
                    .as_ref()
                    .and_then(|column| column[index]),
                vertical_ratio_pct: vertical_ratio.as_ref().and_then(|column| column[index]),
                equivalent_pace_s_per_km: equivalent_pace.as_ref().and_then(|column| column[index]),
                distance_m: distance.as_ref().and_then(|column| column[index]),
            })?;
        }
        emitted += count;
    }
    ensure_end(&mut *reader)
}

pub(super) fn decode_samples(
    blob: &[u8],
    codec: i64,
    expected_count: i64,
) -> Result<Vec<WorkoutSample>> {
    let mut samples = Vec::with_capacity(expected_count.max(0) as usize);
    for_each_sample(blob, codec, expected_count, fields::ALL, |sample| {
        samples.push(sample);
        Ok(())
    })?;
    Ok(samples)
}

pub(super) fn for_each_route_point<F>(
    blob: &[u8],
    codec: i64,
    expected_count: i64,
    mut visit: F,
) -> Result<()>
where
    F: FnMut(RoutePoint) -> Result<()>,
{
    if expected_count <= 0 {
        return Ok(());
    }
    let mut reader = open_reader(blob, codec)?;
    let header = read_header(&mut *reader, KIND_ROUTE, expected_count)?;
    let mut previous = header.base;
    let mut emitted = 0usize;
    while emitted < header.count {
        let count = BLOCK.min(header.count - emitted);
        let timestamps = read_block_timestamps(
            &mut *reader,
            count,
            emitted,
            header.flags,
            header.base,
            &mut previous,
        )?;
        let latitude = read_f64_column(&mut *reader, count, true)?;
        let longitude = read_f64_column(&mut *reader, count, true)?;
        let altitude = read_f64_column(&mut *reader, count, true)?;
        let segment_start = read_flag_column(&mut *reader, count, true)?;
        for index in 0..count {
            visit(RoutePoint {
                segment_start: segment_start[index],
                timestamp: timestamp_at(timestamps[index])?,
                latitude: latitude
                    .as_ref()
                    .and_then(|column| column[index])
                    .ok_or_else(|| invalid("轨迹缺少纬度"))?,
                longitude: longitude
                    .as_ref()
                    .and_then(|column| column[index])
                    .ok_or_else(|| invalid("轨迹缺少经度"))?,
                altitude_m: altitude.as_ref().and_then(|column| column[index]),
            })?;
        }
        emitted += count;
    }
    ensure_end(&mut *reader)
}

pub(super) fn decode_route(
    blob: &[u8],
    codec: i64,
    expected_count: i64,
) -> Result<Vec<RoutePoint>> {
    let mut points = Vec::with_capacity(expected_count.max(0) as usize);
    for_each_route_point(blob, codec, expected_count, |point| {
        points.push(point);
        Ok(())
    })?;
    Ok(points)
}

fn ensure_end(reader: &mut dyn Read) -> Result<()> {
    let mut byte = [0u8; 1];
    match reader.read(&mut byte) {
        Ok(0) => Ok(()),
        Ok(_) => Err(invalid("尾部有多余字节")),
        Err(error) => Err(ZeppBridgeError::DataUnavailable(format!(
            "运动序列解码失败：{error}"
        ))),
    }
}
