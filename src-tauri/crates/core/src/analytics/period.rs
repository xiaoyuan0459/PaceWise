//! 自然周 / 月 / 年统计的区间切分。
//!
//! 统计页的「周、月、年、总」不是滚动窗口：周从周一起，月是自然月，年是
//! 自然年。区间和图表桶都在这里用纯函数算好，存储层只负责按区间取数。

use chrono::{Datelike, Duration, Months, NaiveDate};

/// 统计页可选的四种周期。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StatsPeriod {
    Week,
    Month,
    Year,
    All,
}

impl StatsPeriod {
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "week" => Some(Self::Week),
            "month" => Some(Self::Month),
            "year" => Some(Self::Year),
            "all" => Some(Self::All),
            _ => None,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Week => "week",
            Self::Month => "month",
            Self::Year => "year",
            Self::All => "all",
        }
    }
}

/// 图表按什么粒度聚合。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StatsBucket {
    Day,
    Month,
    Year,
}

impl StatsBucket {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Day => "day",
            Self::Month => "month",
            Self::Year => "year",
        }
    }
}

/// 一个自然周期，以及图表要用的聚合粒度。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct StatsRange {
    pub start: NaiveDate,
    pub end: NaiveDate,
    pub bucket: StatsBucket,
}

/// 一个图表桶的起止日（含两端）。
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct StatsBucketRange {
    pub start: NaiveDate,
    pub end: NaiveDate,
}

/// 按周期算出区间。`offset` 以所选周期为单位前后移动，`all` 会忽略它。
///
/// `earliest` 是库里最早一条跑步的日期；`all` 从那天开始。没有数据时
/// `all` 退化成只包含今天的一天。
pub fn stats_range(
    period: StatsPeriod,
    offset: i64,
    today: NaiveDate,
    earliest: Option<NaiveDate>,
) -> StatsRange {
    let offset = offset.clamp(-520, 520);
    match period {
        StatsPeriod::Week => {
            let monday = today - Duration::days(today.weekday().num_days_from_monday() as i64);
            let start = monday + Duration::weeks(offset);
            StatsRange {
                start,
                end: start + Duration::days(6),
                bucket: StatsBucket::Day,
            }
        }
        StatsPeriod::Month => {
            let months = today.year() as i64 * 12 + (today.month() as i64 - 1) + offset;
            let year = months.div_euclid(12) as i32;
            let month = months.rem_euclid(12) as u32 + 1;
            let start = NaiveDate::from_ymd_opt(year, month, 1).unwrap_or(today);
            StatsRange {
                start,
                end: month_end(start),
                bucket: StatsBucket::Day,
            }
        }
        StatsPeriod::Year => {
            let year = today.year() + offset as i32;
            let start = NaiveDate::from_ymd_opt(year, 1, 1).unwrap_or(today);
            StatsRange {
                start,
                end: NaiveDate::from_ymd_opt(year, 12, 31).unwrap_or(today),
                bucket: StatsBucket::Month,
            }
        }
        StatsPeriod::All => {
            let start = earliest.unwrap_or(today).min(today);
            let span_days = (today - start).num_days();
            let bucket = if span_days < 32 {
                StatsBucket::Day
            } else if span_days <= 730 {
                StatsBucket::Month
            } else {
                StatsBucket::Year
            };
            StatsRange {
                start,
                end: today,
                bucket,
            }
        }
    }
}

/// 上一段周期里有没有可看的数据。
pub fn stats_has_previous(
    period: StatsPeriod,
    offset: i64,
    today: NaiveDate,
    earliest: Option<NaiveDate>,
) -> bool {
    if period == StatsPeriod::All {
        return false;
    }
    earliest.is_some_and(|date| date < stats_range(period, offset, today, earliest).start)
}

/// 下一段周期是否还没走到未来。
pub fn stats_has_next(
    period: StatsPeriod,
    offset: i64,
    today: NaiveDate,
    earliest: Option<NaiveDate>,
) -> bool {
    if period == StatsPeriod::All {
        return false;
    }
    stats_range(period, offset + 1, today, earliest).start <= today
}

/// 把区间切成图表桶，桶按时间顺序排列，覆盖区间里每一天。
pub fn stats_buckets(range: StatsRange) -> Vec<StatsBucketRange> {
    let mut buckets = Vec::new();
    match range.bucket {
        StatsBucket::Day => {
            let mut day = range.start;
            while day <= range.end {
                buckets.push(StatsBucketRange {
                    start: day,
                    end: day,
                });
                day += Duration::days(1);
            }
        }
        StatsBucket::Month => {
            let mut cursor = month_start(range.start);
            while cursor <= range.end {
                let next = cursor
                    .checked_add_months(Months::new(1))
                    .unwrap_or(range.end + Duration::days(1));
                buckets.push(StatsBucketRange {
                    start: cursor.max(range.start),
                    end: (next - Duration::days(1)).min(range.end),
                });
                cursor = next;
            }
        }
        StatsBucket::Year => {
            let mut cursor =
                NaiveDate::from_ymd_opt(range.start.year(), 1, 1).unwrap_or(range.start);
            while cursor <= range.end {
                let next = NaiveDate::from_ymd_opt(cursor.year() + 1, 1, 1)
                    .unwrap_or(range.end + Duration::days(1));
                buckets.push(StatsBucketRange {
                    start: cursor.max(range.start),
                    end: (next - Duration::days(1)).min(range.end),
                });
                cursor = next;
            }
        }
    }
    buckets
}

fn month_start(date: NaiveDate) -> NaiveDate {
    NaiveDate::from_ymd_opt(date.year(), date.month(), 1).unwrap_or(date)
}

fn month_end(start: NaiveDate) -> NaiveDate {
    start
        .checked_add_months(Months::new(1))
        .map(|next| next - Duration::days(1))
        .unwrap_or(start)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("valid date")
    }

    #[test]
    fn week_runs_monday_to_sunday_and_shifts_by_weeks() {
        let today = date(2026, 11, 25);
        let range = stats_range(StatsPeriod::Week, 0, today, None);
        assert_eq!(range.start, date(2026, 11, 23));
        assert_eq!(range.end, date(2026, 11, 29));
        assert_eq!(range.bucket, StatsBucket::Day);
        assert_eq!(stats_buckets(range).len(), 7);

        let previous = stats_range(StatsPeriod::Week, -1, today, None);
        assert_eq!(previous.start, date(2026, 11, 16));
        assert_eq!(previous.end, date(2026, 11, 22));

        assert!(!stats_has_next(StatsPeriod::Week, 0, today, None));
        assert!(stats_has_next(StatsPeriod::Week, -1, today, None));
    }

    #[test]
    fn month_handles_year_boundary() {
        let today = date(2026, 1, 10);
        let previous = stats_range(StatsPeriod::Month, -1, today, None);
        assert_eq!(previous.start, date(2025, 12, 1));
        assert_eq!(previous.end, date(2025, 12, 31));
        assert_eq!(stats_buckets(previous).len(), 31);

        let next = stats_range(StatsPeriod::Month, 1, today, None);
        assert_eq!(next.start, date(2026, 2, 1));
        assert_eq!(next.end, date(2026, 2, 28));
    }

    #[test]
    fn year_is_split_into_months() {
        let today = date(2026, 11, 25);
        let range = stats_range(StatsPeriod::Year, 0, today, None);
        assert_eq!(range.start, date(2026, 1, 1));
        assert_eq!(range.end, date(2026, 12, 31));
        assert_eq!(range.bucket, StatsBucket::Month);
        let buckets = stats_buckets(range);
        assert_eq!(buckets.len(), 12);
        assert_eq!(buckets[0].start, date(2026, 1, 1));
        assert_eq!(buckets[11].end, date(2026, 12, 31));
    }

    #[test]
    fn all_uses_earliest_date_and_chooses_bucket_size() {
        let today = date(2026, 11, 25);
        let short = stats_range(StatsPeriod::All, 0, today, Some(date(2026, 10, 1)));
        assert_eq!(short.start, date(2026, 10, 1));
        assert_eq!(short.end, today);
        assert_eq!(short.bucket, StatsBucket::Month);

        let long = stats_range(StatsPeriod::All, 0, today, Some(date(2022, 1, 1)));
        assert_eq!(long.bucket, StatsBucket::Year);
        assert_eq!(stats_buckets(long).len(), 5);
        assert!(!stats_has_previous(
            StatsPeriod::All,
            0,
            today,
            Some(date(2022, 1, 1))
        ));
        assert!(!stats_has_next(StatsPeriod::All, 0, today, None));
    }

    #[test]
    fn previous_requires_data_before_the_range() {
        let today = date(2026, 11, 25);
        let earliest = Some(date(2026, 11, 24));
        assert!(!stats_has_previous(StatsPeriod::Week, 0, today, earliest));
        assert_eq!(
            stats_buckets(stats_range(StatsPeriod::Month, 0, today, earliest)).len(),
            30
        );
    }
}
