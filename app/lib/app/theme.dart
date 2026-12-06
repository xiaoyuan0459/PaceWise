import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';

/// 品牌橙：唯一的强调色。只用在关键数字、选中的导航和状况带上，不染表面。
const Color brandAccent = Color(0xFFF97316);

/// 「晨跑跑道」的一套颜色：冷灰的中性色阶加一个强调色。
///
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
  });

  factory AppTones.light() => const AppTones(
    brightness: Brightness.light,
    page: Color(0xFFF5F6F8),
    sidebar: Color(0xFFEDEFF2),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFEEF0F3),
    sunken: Color(0xFFE6E9ED),
    hairline: Color(0x1416191D),
    hairlineStrong: Color(0x2916191D),
    textPrimary: Color(0xFF16191D),
    textSecondary: Color(0xFF525A64),
    textMuted: Color(0xFF6B7480),
    accent: brandAccent,
    accentInk: Color(0xFFC2410C),
    accentSoft: Color(0xFFFEEDE1),
    onAccent: Color(0xFF16191D),
    positive: Color(0xFF15803D),
    negative: Color(0xFFB91C1C),
    warning: Color(0xFFB45309),
  );

  factory AppTones.dark() => const AppTones(
    brightness: Brightness.dark,
    page: Color(0xFF131619),
    sidebar: Color(0xFF0E1012),
    card: Color(0xFF1A1E22),
    raised: Color(0xFF24292E),
    sunken: Color(0xFF0E1013),
    hairline: Color(0x14EDEFF2),
    hairlineStrong: Color(0x2EEDEFF2),
    textPrimary: Color(0xFFEDEFF2),
    textSecondary: Color(0xFFA3ABB5),
    textMuted: Color(0xFF7D8792),
    accent: Color(0xFFFB923C),
    accentInk: Color(0xFFFB923C),
    accentSoft: Color(0xFF352B23),
    onAccent: Color(0xFF131619),
    positive: Color(0xFF4ADE80),
    negative: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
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

  /// 进度条底槽这类要「凹下去」的地方。
  final Color sunken;

  /// 卡片和分隔线的细描边，是文字色的 8%。
  final Color hairline;

  /// 输入框描边，文字色的 16%。
  final Color hairlineStrong;

  final Color textPrimary;
  final Color textSecondary;

  /// 只给元信息和说明文字用。
  final Color textMuted;

  final Color accent;

  /// 强调色当文字或线条用时，在浅底上要更深才够对比度。
  final Color accentInk;

  /// 强调色的浅底，给选中的标签和悬停用。
  final Color accentSoft;

  /// 压在强调色实底上的文字色。
  final Color onAccent;

  final Color positive;
  final Color negative;
  final Color warning;

  bool get isDark => brightness == Brightness.dark;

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
    );
  }
}

/// 4px 网格上的固定尺寸。页面和组件都从这里取，不要再写随手数字。
abstract final class AppSpace {
  /// 手机上页面左右留白。
  static const double page = 16;

  /// 宽屏上页面留白。
  static const double pageWide = 24;

  /// 卡片内边距。
  static const double card = 16;

  /// 宽屏卡片内边距。
  static const double cardWide = 20;

  /// 同一组里的间距。
  static const double item = 8;

  /// 卡片之间的间距。
  static const double section = 16;

  /// 宽屏上卡片之间的间距。
  static const double sectionWide = 24;

  /// 列表行上下内边距，行高约 48。
  static const double row = 12;

  static double pageOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 900 ? pageWide : page;

  static double cardOf(BuildContext context) => pageOf(context) == pageWide
      ? cardWide
      : card;

  static double sectionOf(BuildContext context) =>
      pageOf(context) == pageWide ? sectionWide : section;
}

/// 圆角：卡片 16，控件 10，小标签 6，弹层 20。
abstract final class AppRadius {
  static const double panel = 16;
  static const double control = 10;
  static const double tag = 6;
  static const double sheet = 20;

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

  /// 窗口宽度超过它就用侧栏。
  static const double sidebar = 900;
}

ThemeData buildLightTheme({List<String>? fontFamilyFallback}) =>
    _theme(AppTones.light(), fontFamilyFallback);

ThemeData buildDarkTheme({List<String>? fontFamilyFallback}) =>
    _theme(AppTones.dark(), fontFamilyFallback);

/// [fontFamilyFallback] 加在整个字阶上，组件主题里的文字样式也会带上。
ThemeData _theme(AppTones tones, List<String>? fontFamilyFallback) {
  final scheme = _scheme(tones);
  // 字阶要放在构造函数里：它会被合并到当前平台的默认字阶上，
  // 保住安卓的 Roboto 和 Windows 的 Segoe UI，以及各自的中文回退。
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: tones.page,
    splashFactory: InkSparkle.splashFactory,
    textTheme: _textTheme(tones, fontFamilyFallback),
  );

  return base.copyWith(
    extensions: [tones],
    iconTheme: const IconThemeData(size: 20),
    canvasColor: tones.card,
    cardColor: tones.card,
    dividerColor: tones.hairline,
    dividerTheme: DividerThemeData(
      color: tones.hairline,
      thickness: 1,
      space: 1,
    ),
    hoverColor: tones.textPrimary.withValues(alpha: .05),
    highlightColor: tones.textPrimary.withValues(alpha: .06),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: tones.accent,
      selectionColor: tones.accent.withValues(alpha: .28),
      selectionHandleColor: tones.accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: tones.accent,
      linearTrackColor: tones.sunken,
      circularTrackColor: tones.sunken,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: tones.card,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.panelRadius,
        side: BorderSide(color: tones.hairline),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: tones.page,
      surfaceTintColor: Colors.transparent,
      foregroundColor: tones.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge,
      actionsIconTheme: IconThemeData(color: tones.textSecondary, size: 20),
      iconTheme: IconThemeData(color: tones.textSecondary, size: 20),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: tones.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      indicatorColor: tones.accentSoft,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => base.textTheme.labelMedium?.copyWith(
          color: states.contains(WidgetState.selected)
              ? tones.textPrimary
              : tones.textSecondary,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w500
              : null,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? tones.accentInk
              : tones.textSecondary,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tones.raised,
      labelStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textSecondary,
      ),
      hintStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textMuted,
      ),
      helperStyle: base.textTheme.labelMedium,
      prefixStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textMuted,
      ),
      suffixStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textMuted,
      ),
      border: OutlineInputBorder(
        borderRadius: AppRadius.controlRadius,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.controlRadius,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.controlRadius,
        borderSide: BorderSide(color: tones.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.controlRadius,
        borderSide: BorderSide(color: tones.negative, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.controlRadius,
        borderSide: BorderSide(color: tones.negative, width: 1.5),
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.card,
        vertical: 12,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tones.textPrimary,
        foregroundColor: tones.page,
        disabledBackgroundColor: tones.raised,
        disabledForegroundColor: tones.textMuted.withValues(alpha: .5),
        minimumSize: const Size(64, 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.card),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlRadius,
        ),
        textStyle: base.textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tones.textPrimary,
        side: BorderSide(color: tones.hairlineStrong),
        minimumSize: const Size(64, 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.card),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlRadius,
        ),
        textStyle: base.textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tones.textPrimary,
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlRadius,
        ),
        textStyle: base.textTheme.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: tones.textSecondary,
        highlightColor: tones.textPrimary.withValues(alpha: .06),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlRadius,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tones.raised
              : tones.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tones.textPrimary
              : tones.textSecondary,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: tones.hairlineStrong)),
        textStyle: WidgetStatePropertyAll(base.textTheme.labelLarge),
        visualDensity: VisualDensity.compact,
        shape: WidgetStatePropertyAll(
          const RoundedRectangleBorder(
            borderRadius: AppRadius.controlRadius,
          ),
        ),
      ),
      // 选中段只靠底色变化区分，不再打勾。
      selectedIcon: const SizedBox.shrink(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: tones.card,
      selectedColor: tones.accentSoft,
      disabledColor: tones.raised,
      side: BorderSide(color: tones.hairlineStrong),
      labelStyle: base.textTheme.labelLarge?.copyWith(
        color: tones.textPrimary,
      ),
      secondaryLabelStyle: base.textTheme.labelLarge?.copyWith(
        color: tones.accentInk,
      ),
      checkmarkColor: tones.accentInk,
      deleteIconColor: tones.textSecondary,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: const StadiumBorder(),
      showCheckmark: false,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? tones.card
            : tones.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? tones.accent
            : tones.sunken,
      ),
      trackOutlineColor: WidgetStatePropertyAll(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: base.textTheme.bodyMedium,
      subtitleTextStyle: base.textTheme.bodySmall,
      leadingAndTrailingTextStyle: base.textTheme.bodyMedium,
      iconColor: tones.textSecondary,
      textColor: tones.textPrimary,
      minLeadingWidth: 20,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.card,
        vertical: 4,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tones.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: tones.isDark ? .5 : .12),
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
      ),
      titleTextStyle: base.textTheme.titleLarge,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textSecondary,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tones.card,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: tones.card,
      showDragHandle: true,
      dragHandleColor: tones.hairlineStrong,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: tones.textPrimary,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.page,
      ),
      actionTextColor: tones.accent,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.controlRadius,
      ),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: tones.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: tones.isDark ? .5 : .12),
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.controlRadius,
      ),
      textStyle: base.textTheme.bodyMedium?.copyWith(
        color: tones.textPrimary,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tones.textPrimary,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      textStyle: base.textTheme.labelMedium?.copyWith(color: tones.page),
      waitDuration: AppMotion.base,
    ),
    datePickerTheme: DatePickerThemeData(surfaceTintColor: Colors.transparent),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(tones.card),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _FadeUpTransitionsBuilder(),
        TargetPlatform.iOS: _FadeUpTransitionsBuilder(),
        TargetPlatform.windows: _FadeUpTransitionsBuilder(),
        TargetPlatform.macOS: _FadeUpTransitionsBuilder(),
        TargetPlatform.linux: _FadeUpTransitionsBuilder(),
      },
    ),
  );
}

ColorScheme _scheme(AppTones tones) {
  final light = !tones.isDark;
  final base = ColorScheme.fromSeed(
    seedColor: brandAccent,
    brightness: tones.brightness,
  );
  final softNegative = Color.alphaBlend(
    tones.negative.withValues(alpha: light ? .1 : .16),
    tones.card,
  );
  return base.copyWith(
    primary: tones.accent,
    onPrimary: tones.onAccent,
    primaryContainer: tones.accentSoft,
    onPrimaryContainer: tones.accentInk,
    secondary: tones.textSecondary,
    onSecondary: tones.card,
    secondaryContainer: tones.raised,
    onSecondaryContainer: tones.textPrimary,
    tertiary: tones.textSecondary,
    onTertiary: tones.card,
    tertiaryContainer: tones.raised,
    onTertiaryContainer: tones.textPrimary,
    error: tones.negative,
    onError: light ? const Color(0xFFFFFFFF) : const Color(0xFF131619),
    errorContainer: softNegative,
    onErrorContainer: tones.negative,
    surface: tones.card,
    onSurface: tones.textPrimary,
    onSurfaceVariant: tones.textSecondary,
    surfaceDim: tones.page,
    surfaceBright: tones.card,
    surfaceContainerLowest: tones.sunken,
    surfaceContainerLow: tones.card,
    surfaceContainer: tones.card,
    surfaceContainerHigh: tones.raised,
    surfaceContainerHighest: tones.raised,
    outline: tones.hairlineStrong,
    outlineVariant: tones.hairline,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: tones.textPrimary,
    onInverseSurface: tones.page,
    inversePrimary: tones.accent,
    surfaceTint: Colors.transparent,
  );
}

/// 字阶：几个固定的字号，正文 400，标题和数字 500，关键数字 600。
/// 数字都开等宽数位，切换周期时不会左右跳。
TextTheme _textTheme(AppTones tones, List<String>? fontFamilyFallback) {
  const tabular = [FontFeature.tabularFigures()];
  TextStyle style(
    double size,
    double height,
    FontWeight weight, {
    bool figures = false,
    Color? color,
  }) => TextStyle(
    fontSize: size,
    height: height,
    fontWeight: weight,
    letterSpacing: 0,
    color: color ?? tones.textPrimary,
    fontFeatures: figures ? tabular : null,
    fontFamilyFallback: fontFamilyFallback,
  );
  return TextTheme(
    displaySmall: style(44, 1.05, FontWeight.w600, figures: true),
    headlineLarge: style(32, 1.15, FontWeight.w600, figures: true),
    headlineMedium: style(28, 1.2, FontWeight.w600, figures: true),
    headlineSmall: style(24, 1.25, FontWeight.w600, figures: true),
    titleLarge: style(20, 1.3, FontWeight.w500),
    titleMedium: style(16, 1.4, FontWeight.w500),
    titleSmall: style(14, 1.4, FontWeight.w500),
    bodyLarge: style(16, 1.5, FontWeight.w400),
    bodyMedium: style(14, 1.5, FontWeight.w400),
    bodySmall: style(13, 1.45, FontWeight.w400, color: tones.textSecondary),
    labelLarge: style(14, 1.4, FontWeight.w500),
    labelMedium: style(12, 1.35, FontWeight.w400, color: tones.textSecondary),
    labelSmall: style(12, 1.35, FontWeight.w400, color: tones.textSecondary),
  );
}

/// 页面切换：淡入并上浮 10px，和 [AppMotion.curve] 同一条曲线。
class _FadeUpTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeUpTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: AppMotion.curve);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 10 / 800),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
