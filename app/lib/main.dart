import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pacebridge/app/app.dart';
import 'package:pacebridge/app/desktop.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/src/rust/api/app.dart';
import 'package:pacebridge/src/rust/frb_generated.dart';
import 'package:pacebridge/widgets/ui.dart';

Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  debugPrint('PaceWise: rust lib ready');
  try {
    final support = await getApplicationSupportDirectory();
    final dataDir = '${support.path}/data';
    await _applyPendingMaintenance(dataDir);
    debugPrint('PaceWise: support=${support.path}');
    var appInfo = open(dataDir: dataDir);
    debugPrint(
      'PaceWise: opened schema=${appInfo.schemaVersion} ready=${appInfo.analyticsReady}',
    );
    if (!appInfo.analyticsReady) {
      runApp(const _PreparingApp());
      try {
        final computed = await recomputeAnalyticsAsync(windowDays: 365);
        debugPrint('PaceWise: analytics computed for $computed workouts');
        appInfo = info();
      } catch (error, stack) {
        debugPrint('PaceWise analytics failed: $error\n$stack');
      }
    }
    runApp(
      ProviderScope(
        overrides: [appInfoProvider.overrideWithValue(appInfo)],
        child: const PaceBridgeApp(),
      ),
    );
    unawaited(initializeDesktopShell());
  } catch (error, stack) {
    debugPrint('PaceWise startup failed: $error\n$stack');
    runApp(_StartupError(error));
  }
}

/// 数据导入 / 清除必须在 `open` 之前完成。
Future<void> _applyPendingMaintenance(String dataDir) async {
  final directory = Directory(dataDir);
  if (await DataMaintenancePrefs.pendingClear()) {
    for (final name in [
      'zepp.db',
      'zepp.db-wal',
      'zepp.db-shm',
      'auth.json',
      'auth.user-id',
      'official.json',
      'devices.json',
    ]) {
      final file = File('${directory.path}/$name');
      if (await file.exists()) {
        await file.delete();
      }
    }
    await DataMaintenancePrefs.setPendingClear(false);
  }
  final source = await DataMaintenancePrefs.pendingImport();
  if (source != null && source.isNotEmpty) {
    final report = await importLibraryJson(source: source, targetDir: dataDir);
    debugPrint('PaceWise: imported library $report');
    await DataMaintenancePrefs.clearPendingImport();
  }
}

class _PreparingApp extends StatelessWidget {
  const _PreparingApp();

  @override
  Widget build(BuildContext context) {
    final isZh = PlatformDispatcher.instance.locale.languageCode == 'zh';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) {
          final tones = AppTones.of(context);
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: tones.page,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ToneIconBadge(
                      icon: Icons.directions_run_rounded,
                      color: tones.accentInk,
                      size: 60,
                      iconSize: 30,
                      radius: 18,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'PaceWise',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isZh ? '正在更新运动学与跑力模型…' : 'Updating running kinematics…',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: tones.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError(this.error);

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Rust 内核启动失败：$error'),
          ),
        ),
      ),
    );
  }
}
