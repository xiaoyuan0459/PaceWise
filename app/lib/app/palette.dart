import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';

/// 数据类别的固定颜色。
///
/// 界面的颜色都在 [AppTones] 里；这里只给图表、区间和运动类型用——每种颜色
/// 代表一个固定的含义（跑力、跑量、配速……），不跟着主题亮度以外的任何东西变。
/// 页面的标题、图标和说明文字不要用这些颜色，它们用文字色阶。
class AppPalette {
  const AppPalette._();

  static bool _dark(BuildContext context) => AppTones.of(context).isDark;

  static Color _pick(BuildContext context, Color light, Color dark) =>
      _dark(context) ? dark : light;

  /// 跑力就是强调色：它是这个产品最重要的一个数字。
  static Color power(BuildContext context) => AppTones.of(context).accent;

  static Color distance(BuildContext context) =>
      _pick(context, const Color(0xFF2563EB), const Color(0xFF7DAEF8));

  static Color pace(BuildContext context) =>
      _pick(context, const Color(0xFF0F766E), const Color(0xFF2DD4BF));

  static Color load(BuildContext context) =>
      _pick(context, const Color(0xFFB45309), const Color(0xFFFBBF24));

  static Color recovery(BuildContext context) =>
      _pick(context, const Color(0xFF15803D), const Color(0xFF4ADE80));

  static Color heartRate(BuildContext context) =>
      _pick(context, const Color(0xFFC62828), const Color(0xFFF87171));

  static Color cadence(BuildContext context) =>
      _pick(context, const Color(0xFF6E56CF), const Color(0xFFA78BFA));

  static Color interval(BuildContext context) =>
      _pick(context, const Color(0xFFBE185D), const Color(0xFFF472B6));

  /// 强调色当文字用时要用更深的 [AppTones.accentInk] 才够对比度。
  static Color powerInk(BuildContext context) => AppTones.of(context).accentInk;

  /// 配速 / 心率区间色：从轻松到最快，蓝 → 绿 → 黄 → 橙 → 红。
  static Color zone(BuildContext context, int index) => switch (index) {
    0 => distance(context),
    1 => recovery(context),
    2 => load(context),
    3 => power(context),
    4 => heartRate(context),
    _ => cadence(context),
  };

  static Color tint(Color color, {double alpha = .12}) =>
      color.withValues(alpha: alpha);
}
