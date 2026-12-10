import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';

/// 运动数据的语义色。每个指标在图例、读数和标签里使用同一组浅深色。
class AppPalette {
  const AppPalette._();

  static bool _dark(BuildContext context) => AppTones.of(context).isDark;

  static Color _pick(BuildContext context, Color light, Color dark) =>
      _dark(context) ? dark : light;

  static Color power(BuildContext context) =>
      _pick(context, const Color(0xFFAB4613), const Color(0xFFF7AB72));

  static Color distance(BuildContext context) =>
      _pick(context, const Color(0xFF2B579D), const Color(0xFF8AB7F6));

  static Color pace(BuildContext context) =>
      _pick(context, const Color(0xFF146477), const Color(0xFF77D8E6));

  static Color load(BuildContext context) =>
      _pick(context, const Color(0xFF6740A3), const Color(0xFFBCACF5));

  static Color recovery(BuildContext context) =>
      _pick(context, const Color(0xFF276441), const Color(0xFF8FDBA8));

  static Color heartRate(BuildContext context) =>
      _pick(context, const Color(0xFFAB3151), const Color(0xFFFCA1AD));

  static Color cadence(BuildContext context) =>
      _pick(context, const Color(0xFF4F46E5), const Color(0xFF818CF8));

  static Color medal(BuildContext context) =>
      _pick(context, const Color(0xFF825515), const Color(0xFFECC57C));

  static Color sleep(BuildContext context) => cadence(context);

  static Color interval(BuildContext context) =>
      _pick(context, const Color(0xFFA23066), const Color(0xFFEFA1CA));

  static Color powerInk(BuildContext context) =>
      _pick(context, const Color(0xFFC2410C), const Color(0xFFFDBA74));

  /// 五维能力色：耐力蓝 · 速度橙 · 阈值红 · 稳态绿 · 经济紫。
  static Color abilityDimension(BuildContext context, String key) =>
      switch (key) {
        'endurance' => distance(context),
        'speed' => power(context),
        'threshold' => heartRate(context),
        'stability' => recovery(context),
        _ => load(context),
      };

  /// 配速 / 心率区间色：从轻松到最快，钴蓝 → 翠绿 → 青碧 → 金琥 → 橙 → 玫瑰红。
  static Color zone(BuildContext context, int index) => switch (index) {
    0 => distance(context),
    1 => recovery(context),
    2 => pace(context),
    3 => medal(context),
    4 => power(context),
    _ => heartRate(context),
  };

  /// 跑力 5 级量表色阶。
  static Color level(BuildContext context, int index) => switch (index) {
    0 => distance(context),
    1 => pace(context),
    2 => recovery(context),
    3 => medal(context),
    _ => power(context),
  };

  static Color tint(Color color, {double alpha = .12}) =>
      color.withValues(alpha: alpha);

  static Color softSurface(
    BuildContext context,
    Color color, {
    double alpha = .12,
  }) => Color.alphaBlend(
    color.withValues(alpha: AppTones.of(context).isDark ? alpha * 1.45 : alpha),
    AppTones.of(context).card,
  );
}
