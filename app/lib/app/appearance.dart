import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef AppAppearance = ({ThemeMode mode, bool systemAccent, bool saving});

const defaultAppearance = (
  mode: ThemeMode.system,
  systemAccent: false,
  saving: false,
);

final appearanceProvider =
    AsyncNotifierProvider<AppearanceNotifier, AppAppearance>(
      AppearanceNotifier.new,
    );

class AppearanceNotifier extends AsyncNotifier<AppAppearance> {
  static const _modeKey = 'appearance_theme_mode_v1';
  static const _accentKey = 'appearance_system_accent_v1';

  @override
  Future<AppAppearance> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_modeKey);
      return (
        mode: ThemeMode.values.firstWhere(
          (mode) => mode.name == savedMode,
          orElse: () => ThemeMode.system,
        ),
        systemAccent: prefs.getBool(_accentKey) ?? false,
        saving: false,
      );
    } on Exception {
      return defaultAppearance;
    }
  }

  Future<bool> setMode(ThemeMode mode) => _save(
    (prefs) => prefs.setString(_modeKey, mode.name),
    (current) =>
        (mode: mode, systemAccent: current.systemAccent, saving: false),
  );

  Future<bool> setSystemAccent(bool enabled) => _save(
    (prefs) => prefs.setBool(_accentKey, enabled),
    (current) => (mode: current.mode, systemAccent: enabled, saving: false),
  );

  Future<bool> _save(
    Future<bool> Function(SharedPreferences) persist,
    AppAppearance Function(AppAppearance) update,
  ) async {
    if (state.isLoading) return false;
    final current = state.value ?? defaultAppearance;
    if (current.saving) return false;
    state = AsyncData((
      mode: current.mode,
      systemAccent: current.systemAccent,
      saving: true,
    ));
    var saved = false;
    try {
      saved = await persist(await SharedPreferences.getInstance());
    } on Exception {
      saved = false;
    }
    if (ref.mounted) state = AsyncData(saved ? update(current) : current);
    return saved;
  }
}

class SystemAccentScope extends InheritedWidget {
  const SystemAccentScope({
    required this.available,
    required this.darkTheme,
    required super.child,
    super.key,
  });

  final bool available;
  final ThemeData darkTheme;

  static ThemeData? darkThemeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SystemAccentScope>()
      ?.darkTheme;

  static bool isAvailable(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SystemAccentScope>()
          ?.available ??
      false;

  @override
  bool updateShouldNotify(SystemAccentScope oldWidget) =>
      available != oldWidget.available || darkTheme != oldWidget.darkTheme;
}
