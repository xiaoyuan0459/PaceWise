import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 一次同步的结果，页面只负责翻译和展示。
class SyncOutcome {
  const SyncOutcome({
    required this.success,
    required this.days,
    required this.records,
    this.message,
    this.channels = const [],
  });

  final bool success;
  final int days;
  final int records;
  final String? message;
  final List<rust.SyncChannelSummaryDto> channels;
}

/// 本次增量同步要拉多少天。
///
/// 首次回填按设置里的年数（默认 1 年）；之后只补上次成功同步到现在的空档，
/// 再加 2 天重叠——手表数据传到云端可能晚一两天，跨零点的记录也需要重看。
/// 上限仍是 180 天。
int syncDaysFor(DateTime? lastSync, {DateTime? now, int historyYears = 1}) {
  if (lastSync == null) return (historyYears.clamp(1, 10)) * 365;
  final gap = (now ?? DateTime.now()).difference(lastSync).inDays;
  return (gap + 2).clamp(2, 180);
}

/// 启动时自动同步的最小间隔：刚同步过就不重复拉。
const autoSyncMinInterval = Duration(minutes: 30);

/// 启动时要不要自动同步。
///
/// 首次同步（没有成功记录）留给用户自己触发：要回填历史，应该在 Wi-Fi 下明确开始。
bool shouldAutoSync(
  DateTime? lastSync, {
  DateTime? now,
  Duration minInterval = autoSyncMinInterval,
}) {
  if (lastSync == null) return false;
  return (now ?? DateTime.now()).difference(lastSync) >= minInterval;
}

/// 同一时间只跑一次同步：手动和启动自动同步撞上时共用同一次结果。
Future<SyncOutcome>? _current;

/// 是否有同步正在进行（手动或自动）。
bool get syncInFlight => _current != null;

/// 首次同步按设置的年限回填，之后按上次同步时间做增量。
Future<SyncOutcome> performSync() {
  final running = _current;
  if (running != null) return running;
  final future = _runSync();
  _current = future;
  future.whenComplete(() {
    if (identical(_current, future)) _current = null;
  });
  return future;
}

/// 按设置里的年数补全历史。
Future<SyncOutcome> performHistorySync() {
  final running = _current;
  if (running != null) return running;
  final future = _runHistorySync();
  _current = future;
  future.whenComplete(() {
    if (identical(_current, future)) _current = null;
  });
  return future;
}

Future<SyncOutcome> _runSync() async {
  final lastSync = await SyncPrefs.lastSync();
  final years = await SyncPrefs.historyYears();
  final days = syncDaysFor(lastSync, historyYears: years);
  return _syncDays(days);
}

Future<SyncOutcome> _runHistorySync() async {
  final years = await SyncPrefs.historyYears();
  return _syncDays(years.clamp(1, 10) * 365);
}

Future<SyncOutcome> _syncDays(int days) async {
  try {
    final report = await rust.syncAll(days: days);
    final messages = report.channels
        .where((channel) => !channel.success && channel.message != null)
        .map((channel) => '${channel.channel}: ${channel.message}')
        .join('；');
    if (report.success) {
      await SyncPrefs.recordNow();
    } else {
      await SyncPrefs.recordError(messages.isEmpty ? 'Sync failed' : messages);
    }
    return SyncOutcome(
      success: report.success,
      days: days,
      records: report.recordsWritten.toInt(),
      message: messages.isEmpty ? null : messages,
      channels: report.channels,
    );
  } catch (error) {
    await SyncPrefs.recordError('$error');
    return SyncOutcome(
      success: false,
      days: days,
      records: 0,
      message: '$error',
    );
  }
}

/// 启动时静默做一次增量同步。
///
/// 返回 null 表示这次不需要同步（没授权、从没同步过、刚同步过或已有同步在跑）。
Future<SyncOutcome?> autoSyncOnStartup() async {
  if (syncInFlight) return null;
  final lastSync = await SyncPrefs.lastSync();
  if (!shouldAutoSync(lastSync)) return null;
  final official = bridgeCall(() => rust.authStatus());
  final advanced = bridgeCall(() => rust.advancedStatus());
  if ((official == null || !official.authorized) &&
      (advanced == null || !advanced.configured)) {
    return null;
  }
  return performSync();
}
