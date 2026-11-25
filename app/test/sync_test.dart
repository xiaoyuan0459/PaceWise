import 'package:flutter_test/flutter_test.dart';
import 'package:pacebridge/data/sync.dart';

void main() {
  test('first sync backfills a year', () {
    expect(syncDaysFor(null), 365);
  });

  test('later syncs only cover the gap plus a two-day overlap', () {
    final now = DateTime(2026, 11, 25, 12);
    expect(syncDaysFor(now.subtract(const Duration(days: 3)), now: now), 5);
    expect(syncDaysFor(now, now: now), 2);
    expect(syncDaysFor(now.add(const Duration(days: 2)), now: now), 2);
  });

  test('a long gap is capped at 180 days', () {
    final now = DateTime(2026, 11, 25, 12);
    expect(syncDaysFor(now.subtract(const Duration(days: 400)), now: now), 180);
  });

  test('startup auto sync skips the first run and recent syncs', () {
    final now = DateTime(2026, 11, 25, 12);
    expect(shouldAutoSync(null, now: now), isFalse);
    expect(
      shouldAutoSync(now.subtract(const Duration(minutes: 5)), now: now),
      isFalse,
    );
    expect(
      shouldAutoSync(
        now.subtract(const Duration(minutes: 31)),
        now: now,
      ),
      isTrue,
    );
    expect(
      shouldAutoSync(now.subtract(const Duration(days: 3)), now: now),
      isTrue,
    );
  });
}
