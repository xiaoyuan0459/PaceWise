import 'package:material_ui/material_ui.dart';

/// 固定的语义色。
///
/// 动态取色只决定页面的主色和容器色；跑力、距离、配速这些数据类别需要稳定
/// 的颜色，换壁纸或换主题时不能跟着变。浅色和深色各一套，保证对比度。
class AppPalette {
  const AppPalette._();

  static bool _dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color _pick(BuildContext context, Color light, Color dark) =>
      _dark(context) ? dark : light;

  static Color power(BuildContext context) =>
      _pick(context, const Color(0xFFEA580C), const Color(0xFFFB923C));

  static Color distance(BuildContext context) =>
      _pick(context, const Color(0xFF2563EB), const Color(0xFF60A5FA));

  static Color pace(BuildContext context) =>
      _pick(context, const Color(0xFF0D9488), const Color(0xFF2DD4BF));

  static Color load(BuildContext context) =>
      _pick(context, const Color(0xFFCA8A04), const Color(0xFFFACC15));

  static Color recovery(BuildContext context) =>
      _pick(context, const Color(0xFF16A34A), const Color(0xFF4ADE80));

  static Color heartRate(BuildContext context) =>
      _pick(context, const Color(0xFFDC2626), const Color(0xFFF87171));

  static Color cadence(BuildContext context) =>
      _pick(context, const Color(0xFF9333EA), const Color(0xFFC084FC));

  static Color interval(BuildContext context) =>
      _pick(context, const Color(0xFFDB2777), const Color(0xFFF472B6));

  /// 配速 / 心率区间色：从轻松到最快。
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
