import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/tokens.dart';

export 'package:pacebridge/app/tokens.dart';

ThemeData buildLightTheme({
  List<String>? fontFamilyFallback,
  ColorScheme? systemAccent,
}) =>
    _theme(AppTones.light().withSystemAccent(systemAccent), fontFamilyFallback);

ThemeData buildDarkTheme({
  List<String>? fontFamilyFallback,
  ColorScheme? systemAccent,
}) =>
    _theme(AppTones.dark().withSystemAccent(systemAccent), fontFamilyFallback);

/// [fontFamilyFallback] 加在整个字阶上，组件主题里的文字样式也会带上。
ThemeData _theme(AppTones tones, List<String>? fontFamilyFallback) {
  final scheme = _scheme(tones);
  // 字阶要放在构造函数里：它会被合并到当前平台的默认字阶上，
  // 保住安卓的 Roboto 和 Windows 的 Segoe UI，以及各自的中文回退。
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: tones.page,
    splashFactory: InkRipple.splashFactory,
    focusColor: tones.accent.withValues(alpha: .22),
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
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: AppRadius.controlRadius,
      ),
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => base.textTheme.labelMedium?.copyWith(
          color: states.contains(WidgetState.selected)
              ? tones.accentInk
              : tones.textSecondary,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 20,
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
      hintStyle: base.textTheme.bodyMedium?.copyWith(color: tones.textMuted),
      helperStyle: base.textTheme.labelMedium,
      prefixStyle: base.textTheme.bodyMedium?.copyWith(color: tones.textMuted),
      suffixStyle: base.textTheme.bodyMedium?.copyWith(color: tones.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tones.hairlineStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tones.hairlineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tones.accentInk, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tones.negative, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tones.negative, width: 1.5),
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tones.accent,
        foregroundColor: tones.onAccent,
        disabledBackgroundColor: tones.sunken,
        disabledForegroundColor: tones.textMuted.withValues(alpha: .6),
        elevation: 0,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: tones.card,
        foregroundColor: tones.textPrimary,
        side: BorderSide(color: tones.hairlineStrong),
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: base.textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tones.accentInk,
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlRadius,
        ),
        textStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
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
              ? tones.accentSoft
              : tones.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tones.accentInk
              : tones.textSecondary,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? tones.accent.withValues(alpha: .35)
                : tones.hairlineStrong,
          ),
        ),
        textStyle: WidgetStatePropertyAll(
          base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
        ),
        visualDensity: VisualDensity.compact,
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      labelStyle: base.textTheme.labelLarge?.copyWith(color: tones.textPrimary),
      secondaryLabelStyle: base.textTheme.labelLarge?.copyWith(
        color: tones.accentInk,
        fontWeight: FontWeight.w600,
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
        (states) =>
            states.contains(WidgetState.selected) ? tones.accent : tones.sunken,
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
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(color: tones.page),
      actionTextColor: tones.page,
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
      textStyle: base.textTheme.bodyMedium?.copyWith(color: tones.textPrimary),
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
    titleLarge: style(20, 1.25, FontWeight.w600),
    titleMedium: style(16, 1.4, FontWeight.w500),
    titleSmall: style(14, 1.4, FontWeight.w500),
    bodyLarge: style(16, 1.5, FontWeight.w400),
    bodyMedium: style(14, 1.5, FontWeight.w400),
    bodySmall: style(13, 1.45, FontWeight.w400, color: tones.textSecondary),
    labelLarge: style(14, 1.4, FontWeight.w500),
    labelMedium: style(12, 1.35, FontWeight.w400, color: tones.textSecondary),
    labelSmall: style(12, 1.35, FontWeight.w400, color: tones.textMuted),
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
    if (!AppMotion.enabled(context)) return child;
    final curved = animation.drive(CurveTween(curve: AppMotion.curve));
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
