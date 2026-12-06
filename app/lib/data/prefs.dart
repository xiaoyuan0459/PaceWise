import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 首次进入概览时的隐私提示只显示一次。
class PrivacyNoticeStore {
  static const _seenKey = 'privacy_notice_seen_v1';

  static Future<bool> shouldShow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool(_seenKey) ?? false);
    } catch (_) {
      // 插件不可用（widget test）时不弹窗，别让提示挡住页面。
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenKey, true);
    } catch (_) {}
  }
}

/// 上次成功同步的时间；首次同步要用更长的窗口。
class SyncState {
  const SyncState({this.lastSync, this.lastError});

  final DateTime? lastSync;
  final String? lastError;

  bool get hasSynced => lastSync != null;
}

class SyncPrefs {
  static const _lastSyncKey = 'last_sync_epoch_ms';
  static const _lastErrorKey = 'last_sync_error_v1';
  static const _historyYearsKey = 'sync_history_years';
  static const defaultHistoryYears = 1;
  static const historyYearOptions = [1, 2, 3, 5, 10];

  static Future<DateTime?> lastSync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(_lastSyncKey);
      if (millis == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(millis);
    } catch (_) {
      return null;
    }
  }

  static Future<void> recordNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
      await prefs.remove(_lastErrorKey);
    } catch (_) {}
  }

  static Future<String?> lastError() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_lastErrorKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> recordError(String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastErrorKey, message);
    } catch (_) {}
  }

  /// 首次同步 / 补全历史要拉几年，默认 1 年。
  static Future<int> historyYears() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final years = prefs.getInt(_historyYearsKey);
      if (years == null || !historyYearOptions.contains(years)) {
        return defaultHistoryYears;
      }
      return years;
    } catch (_) {
      return defaultHistoryYears;
    }
  }

  static Future<void> setHistoryYears(int years) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_historyYearsKey, years);
    } catch (_) {}
  }
}

final syncStateProvider = FutureProvider<SyncState>((ref) async {
  final lastSync = await SyncPrefs.lastSync();
  final lastError = await SyncPrefs.lastError();
  return SyncState(lastSync: lastSync, lastError: lastError);
});

/// 数据导入 / 清除要等下次启动、在打开数据库之前做。
class DataMaintenancePrefs {
  static const _pendingImportKey = 'pending_import_source_v1';
  static const _pendingClearKey = 'pending_clear_local_v1';

  static Future<String?> pendingImport() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_pendingImportKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPendingImport(String source) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingImportKey, source);
    } catch (_) {}
  }

  static Future<void> clearPendingImport() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingImportKey);
    } catch (_) {}
  }

  static Future<bool> pendingClear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_pendingClearKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setPendingClear(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_pendingClearKey, value);
    } catch (_) {}
  }
}
