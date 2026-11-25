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
  });

  final bool success;
  final int days;
  final int records;
  final String? message;
}

/// 本次同步要拉多少天。
///
/// 首次回填 365 天；之后只补上次成功同步到现在的空档，再加 2 天重叠——
/// 手表数据传到云端可能晚一两天，跨零点的记录也需要重看。上限仍是 180 天。
int syncDaysFor(DateTime? lastSync, {DateTime? now}) {
  if (lastSync == null) return 365;
  final gap = (now ?? DateTime.now()).difference(lastSync).inDays;
  return (gap + 2).clamp(2, 180);
}

/// 启动时自动同步的最小间隔：刚同步过就不重复拉。
const autoSyncMinInterval = Duration(minutes: 30);

/// 启动时要不要自动同步。
///
/// 首次同步（没有成功记录）留给用户自己触发：要回填 365 天，应该在 Wi-Fi 下明确开始。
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

/// 首次同步回填 365 天，之后按上次同步时间做增量。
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

Future<SyncOutcome> _runSync() async {
  final lastSync = await SyncPrefs.lastSync();
  final days = syncDaysFor(lastSync);
  try {
    final report = await rust.syncOfficial(days: days);
    if (report.success) {
      await SyncPrefs.recordNow();
    }
    return SyncOutcome(
      success: report.success,
      days: days,
      records: report.recordsWritten.toInt(),
      message: report.message,
    );
  } catch (error) {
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
  final status = bridgeCall(() => rust.authStatus());
  if (status == null || !status.authorized) return null;
  return performSync();
}
