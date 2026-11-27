import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

/// Windows 桌面壳：窗口尺寸记忆、关闭到托盘、托盘菜单与后台同步。
///
/// 其他平台什么都不做；所有插件调用都只在 `Platform.isWindows` 分支里。
class DesktopShell with WindowListener, TrayListener {
  DesktopShell._();

  static final instance = DesktopShell._();
  static const _boundsKey = 'desktop_window_bounds_v1';
  static const _syncInterval = Duration(hours: 6);

  bool _initialized = false;
  bool _quitting = false;
  Timer? _syncTimer;

  Future<void> initialize() async {
    if (_initialized || !Platform.isWindows) return;
    _initialized = true;
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      size: Size(1280, 820),
      minimumSize: Size(1000, 640),
      center: true,
      title: '智跑 AI',
      titleBarStyle: TitleBarStyle.normal,
    );
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    windowManager.waitUntilReadyToShow(options, () async {
      final bounds = await _loadBounds();
      if (bounds != null) {
        await windowManager.setBounds(bounds);
      }
      await windowManager.show();
      await windowManager.focus();
      await _setupTray();
    });
    _syncTimer = Timer.periodic(_syncInterval, (_) {
      unawaited(performSync());
    });
  }

  Future<void> _setupTray() async {
    try {
      final icon = await _materializeIcon();
      if (icon != null) {
        await trayManager.setIcon(icon, isTemplate: false);
      }
      await trayManager.setToolTip('智跑 AI');
      await trayManager.setContextMenu(
        Menu(
          items: [
            MenuItem(key: 'show', label: '打开主窗口'),
            MenuItem(key: 'sync', label: '立即同步'),
            MenuItem.separator(),
            MenuItem(key: 'quit', label: '退出'),
          ],
        ),
      );
      trayManager.addListener(this);
    } catch (_) {}
  }

  Future<String?> _materializeIcon() async {
    try {
      final bytes = await rootBundle.load('assets/app_icon.ico');
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}app_icon.ico');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<Rect?> _loadBounds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_boundsKey);
      if (raw == null || raw.length != 4) return null;
      final values = raw.map(double.tryParse).toList();
      if (values.any((value) => value == null)) return null;
      return Rect.fromLTWH(values[0]!, values[1]!, values[2]!, values[3]!);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveBounds() async {
    try {
      final bounds = await windowManager.getBounds();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_boundsKey, [
        bounds.left.toString(),
        bounds.top.toString(),
        bounds.width.toString(),
        bounds.height.toString(),
      ]);
    } catch (_) {}
  }

  void _showWindow() {
    windowManager.show();
    windowManager.focus();
  }

  Future<void> _quit() async {
    _quitting = true;
    await _saveBounds();
    await trayManager.destroy();
    await windowManager.destroy();
  }

  @override
  void onWindowClose() {
    if (_quitting) return;
    unawaited(_saveBounds());
    windowManager.hide();
  }

  @override
  void onTrayIconMouseDown() => _showWindow();

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        _showWindow();
        break;
      case 'sync':
        unawaited(performSync());
        break;
      case 'quit':
        unawaited(_quit());
        break;
    }
  }

  void dispose() {
    _syncTimer?.cancel();
    if (_initialized && Platform.isWindows) {
      windowManager.removeListener(this);
      trayManager.removeListener(this);
    }
  }
}

/// 桌面壳启动；非 Windows 直接返回。
Future<void> initializeDesktopShell() => DesktopShell.instance.initialize();
