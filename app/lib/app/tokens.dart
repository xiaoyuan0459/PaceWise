import 'package:material_ui/material_ui.dart';

const Color brandAccent = Color(0xFF087458);

/// 界面里的颜色都从这里取，页面不要写死色值。浅色和深色各一套；
/// [of] 在没有装扩展的测试环境里会退回到对应亮度的一套。
class AppTones extends ThemeExtension<AppTones> {
  const AppTones({
    required this.brightness,
    required this.page,
    required this.sidebar,
    required this.card,
    required this.raised,
    required this.sunken,
    required this.hairline,
    required this.hairlineStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.onAccent,
    required this.positive,
    required this.negative,
    required this.warning,
    required this.positiveSoft,
    required this.negativeSoft,
    required this.warningSoft,
    required this.info,
    required this.infoSoft,
    required this.cardShadow,
  });

  factory AppTones.light() => const AppTones(
    brightness: Brightness.light,
    page: Color(0xFFF4F6F5),
    sidebar: Color(0xFFEBEFED),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFF3F6F4),
    sunken: Color(0xFFE4EBE7),
    hairline: Color(0x1A152723),
    hairlineStrong: Color(0x5C152723),
    textPrimary: Color(0xFF14231F),
    textSecondary: Color(0xFF41534C),
    textMuted: Color(0xFF53655E),
    accent: brandAccent,
    accentInk: Color(0xFF077359),
    accentSoft: Color(0xFFDCF5EC),
    onAccent: Color(0xFFFFFFFF),
    positive: Color(0xFF17613D),
    negative: Color(0xFFAA292F),
    warning: Color(0xFF814708),
    positiveSoft: Color(0xFFE5F6EB),
    negativeSoft: Color(0xFFFEEAEA),
    warningSoft: Color(0xFFFEF4DC),
    info: Color(0xFF285AA8),
    infoSoft: Color(0xFFE6EEFE),
    cardShadow: Color(0x0B0F172A),
  );

  factory AppTones.dark() => const AppTones(
    brightness: Brightness.dark,
    page: Color(0xFF101614),
    sidebar: Color(0xFF0C1210),
    card: Color(0xFF19221E),
    raised: Color(0xFF222D28),
    sunken: Color(0xFF111915),
    hairline: Color(0x24DEE8E2),
    hairlineStrong: Color(0x70DEE8E2),
    textPrimary: Color(0xFFEEF6F1),
    textSecondary: Color(0xFFBBCBC3),
    textMuted: Color(0xFFA0B3A8),
    accent: Color(0xFF75DCB8),
    accentInk: Color(0xFF8BE5C5),
    accentSoft: Color(0xFF193B30),
    onAccent: Color(0xFF072118),
    positive: Color(0xFF4ADE80),
    negative: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
    positiveSoft: Color(0xFF152D21),
    negativeSoft: Color(0xFF36191E),
    warningSoft: Color(0xFF332512),
    info: Color(0xFF60A5FA),
    infoSoft: Color(0xFF18253A),
    cardShadow: Color(0x3D000000),
  );

  final Brightness brightness;

  /// 页面底色。
  final Color page;

  /// 桌面侧栏，比页面底色再深一级。
  final Color sidebar;

  /// 卡片和浮层。
  final Color card;

  /// 输入框、悬停和选中的行。
  final Color raised;

  /// 进度条底槽和柱状图背景轨道。
  final Color sunken;

  /// 卡片和分隔线的细描边。
  final Color hairline;

  /// 输入框描边。
  final Color hairlineStrong;

  final Color textPrimary;
  final Color textSecondary;

  /// 只给元信息和说明文字用。
  final Color textMuted;

  final Color accent;

  /// 强调色当文字或线条用时，在浅底上更深以保证对比度。
  final Color accentInk;

  /// 强调色的浅底，给选中的标签、导航胶囊和主卡片浅底使用。
  final Color accentSoft;

  /// 压在强调色实底上的文字色。
  final Color onAccent;

  final Color positive;
  final Color negative;
  final Color warning;

  final Color positiveSoft;
  final Color negativeSoft;
  final Color warningSoft;
  final Color info;
  final Color infoSoft;
  final Color cardShadow;

  bool get isDark => brightness == Brightness.dark;

  /// 用系统强调色重新生成 M3 色阶，保留图表语义色和训练界面的中性色。
  AppTones withSystemAccent(ColorScheme? system) {
    if (system == null) return this;
    final accessible = ColorScheme.fromSeed(
      seedColor: system.primary,
      brightness: brightness,
      contrastLevel: .5,
    );
    return copyWith(
      accent: accessible.primary,
      onAccent: accessible.onPrimary,
      accentInk: accessible.primary,
      accentSoft: Color.alphaBlend(
        accessible.primary.withValues(alpha: isDark ? .16 : .10),
        card,
      ),
    );
  }

  static AppTones of(BuildContext context) =>
      Theme.of(context).extension<AppTones>() ??
      (Theme.of(context).brightness == Brightness.dark
          ? AppTones.dark()
          : AppTones.light());

  @override
  AppTones copyWith({
    Brightness? brightness,
    Color? page,
    Color? sidebar,
    Color? card,
    Color? raised,
    Color? sunken,
    Color? hairline,
    Color? hairlineStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentInk,
    Color? accentSoft,
    Color? onAccent,
    Color? positive,
    Color? negative,
    Color? warning,
    Color? positiveSoft,
    Color? negativeSoft,
    Color? warningSoft,
    Color? info,
    Color? infoSoft,
    Color? cardShadow,
  }) {
    return AppTones(
      brightness: brightness ?? this.brightness,
      page: page ?? this.page,
      sidebar: sidebar ?? this.sidebar,
      card: card ?? this.card,
      raised: raised ?? this.raised,
      sunken: sunken ?? this.sunken,
      hairline: hairline ?? this.hairline,
      hairlineStrong: hairlineStrong ?? this.hairlineStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      positive: positive ?? this.positive,
      negative: negative ?? this.negative,
      warning: warning ?? this.warning,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      negativeSoft: negativeSoft ?? this.negativeSoft,
      warningSoft: warningSoft ?? this.warningSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppTones lerp(ThemeExtension<AppTones>? other, double t) {
    if (other is! AppTones) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTones(
      brightness: t < .5 ? brightness : other.brightness,
      page: mix(page, other.page),
      sidebar: mix(sidebar, other.sidebar),
      card: mix(card, other.card),
      raised: mix(raised, other.raised),
      sunken: mix(sunken, other.sunken),
      hairline: mix(hairline, other.hairline),
      hairlineStrong: mix(hairlineStrong, other.hairlineStrong),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      accentInk: mix(accentInk, other.accentInk),
      accentSoft: mix(accentSoft, other.accentSoft),
      onAccent: mix(onAccent, other.onAccent),
      positive: mix(positive, other.positive),
      negative: mix(negative, other.negative),
      warning: mix(warning, other.warning),
      positiveSoft: mix(positiveSoft, other.positiveSoft),
      negativeSoft: mix(negativeSoft, other.negativeSoft),
      warningSoft: mix(warningSoft, other.warningSoft),
      info: mix(info, other.info),
      infoSoft: mix(infoSoft, other.infoSoft),
      cardShadow: mix(cardShadow, other.cardShadow),
    );
  }
}

/// 8 px 主网格，4 px 用于标题、标签等紧凑分组。
abstract final class AppSpace {
  static const double unit = 8;
  static const double touchTarget = 48;

  /// 手机上页面左右留白。
  static const double page = 16;

  /// 宽屏上页面留白。
  static const double pageWide = 32;

  /// 卡片内边距。
  static const double card = 16;

  /// 宽屏卡片内边距。
  static const double cardWide = 24;

  /// 同一组里的间距。
  static const double item = 8;

  /// 卡片之间的间距。
  static const double section = 24;

  /// 宽屏上卡片之间的间距。
  static const double sectionWide = 24;

  /// 列表行上下内边距，行高约 48。
  static const double row = 12;

  static double pageOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= AppBreakpoints.expandedSidebar
      ? pageWide
      : page;

  static double cardOf(BuildContext context) =>
      pageOf(context) == pageWide ? cardWide : card;

  static double sectionOf(BuildContext context) =>
      pageOf(context) == pageWide ? sectionWide : section;
}

/// 圆角按卡片、控件、小标签和弹层分级。
abstract final class AppRadius {
  static const double panel = 20;
  static const double control = 12;
  static const double tag = 8;
  static const double sheet = 24;

  /// 卡片里面再套一层的表面。外圆角减去内边距，最小 4。
  static double nested(double padding) => (panel - padding).clamp(4.0, panel);

  static const BorderRadius panelRadius = BorderRadius.all(
    Radius.circular(panel),
  );
  static const BorderRadius controlRadius = BorderRadius.all(
    Radius.circular(control),
  );
}

/// 内容区的断点，按去掉侧栏以后的内容宽度算，不看整个窗口。
abstract final class AppBreakpoints {
  /// 两栏排布的最小内容宽度。
  static const double twoColumn = 760;

  /// 列表里的数值列开始并排、不再换行的最小宽度。
  static const double relaxed = 560;

  static const double sidebar = 760;
  static const double expandedSidebar = 1120;
  static const double maxContent = 1344;
  static const double workoutSplit = 920;
  static const double railWidth = 72;
  static const double sidebarWidth = 224;
}
