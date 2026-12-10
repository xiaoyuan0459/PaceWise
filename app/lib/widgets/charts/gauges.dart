import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/charts/chart_common.dart';

/// 跑力 / 负荷仪表盘：220° 渐变弧，中心突出等宽大数字与等级标签，支持丝滑扫弧动画。
class PowerArcGauge extends StatelessWidget {
  const PowerArcGauge({
    required this.value,
    this.min = 20,
    this.max = 70,
    this.unit,
    this.badge,
    this.color,
    this.arcColors,
    this.size = 132,
    this.fractionDigits = 1,
    super.key,
  });

  final double? value;
  final double min;
  final double max;
  final String? unit;
  final String? badge;
  final Color? color;
  final List<Color>? arcColors;
  final double size;
  final int fractionDigits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final levelColors = [
      AppPalette.level(context, 0),
      AppPalette.level(context, 1),
      AppPalette.level(context, 2),
      AppPalette.level(context, 3),
      AppPalette.level(context, 4),
    ];
    final ratio = value == null || max <= min
        ? 0.0
        : ((value! - min) / (max - min)).clamp(0.0, 1.0);
    final accent =
        color ??
        (value == null
            ? tones.textMuted
            : levelColors[(ratio * levelColors.length).floor().clamp(
                0,
                levelColors.length - 1,
              )]);
    final colors = arcColors ?? [accent.withValues(alpha: .35), accent];

    return SizedBox(
      width: size,
      height: size * .86,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value == null ? 0 : 1),
          duration: AppMotion.resolve(context, AppMotion.chart),
          curve: AppMotion.curve,
          builder: (context, anim, _) {
            final animatedVal = value == null
                ? null
                : min + (value! - min) * anim;
            final formatted = value == null
                ? '--'
                : anim >= .999
                ? (fractionDigits <= 0
                      ? value!.round().toString()
                      : value!.toStringAsFixed(fractionDigits))
                : (fractionDigits <= 0
                      ? animatedVal!.round().toString()
                      : animatedVal!.toStringAsFixed(fractionDigits));

            return CustomPaint(
              painter: _ArcGaugePainter(
                ratio: value == null ? 0 : ratio * anim,
                hasValue: value != null && anim > .01,
                trackColor: tones.sunken,
                arcColors: colors,
                accentColor: accent,
                dotRingColor: tones.card,
              ),
              child: Padding(
                padding: EdgeInsets.only(top: size * .18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      formatted,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: size * .24,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                        color: value == null
                            ? tones.textMuted
                            : tones.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (unit != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        unit!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tones.textSecondary,
                        ),
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: accent.withValues(alpha: .28),
                          ),
                        ),
                        child: Text(
                          badge!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  const _ArcGaugePainter({
    required this.ratio,
    required this.hasValue,
    required this.trackColor,
    required this.arcColors,
    required this.accentColor,
    required this.dotRingColor,
  });

  final double ratio;
  final bool hasValue;
  final Color trackColor;
  final List<Color> arcColors;
  final Color accentColor;
  final Color dotRingColor;

  static const double _start = 160 * math.pi / 180;
  static const double _sweep = 220 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const stroke = 8.5;
    final diameter = math.min(size.width, size.height / .86) - stroke;
    final center = Offset(size.width / 2, (diameter + stroke) / 2);
    final rect = Rect.fromCenter(
      center: center,
      width: diameter,
      height: diameter,
    );

    canvas.drawArc(
      rect,
      _start,
      _sweep,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    if (!hasValue) return;
    final activeSweep = math.max(_sweep * ratio, .06);
    canvas.drawArc(
      rect,
      _start,
      activeSweep,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: _start,
          endAngle: _start + _sweep,
          colors: arcColors.length >= 2
              ? arcColors
              : [accentColor, accentColor],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    final angle = _start + _sweep * ratio;
    final radius = diameter / 2;
    final end = Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
    paintChartDot(canvas, end, 4.5, accentColor, dotRingColor);
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.hasValue != hasValue ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.accentColor != accentColor;
}

/// 紧凑评分环：用于训练质量评分和计划评估分数展示，带平滑填充与计数动画。
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    required this.score,
    this.color,
    this.caption,
    this.size = 76,
    this.strokeWidth = 7,
    super.key,
  });

  final double? score;
  final Color? color;
  final String? caption;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final clamped = score?.clamp(0.0, 100.0).toDouble();
    final ringColor =
        color ??
        (clamped == null
            ? tones.textMuted
            : clamped >= 80
            ? tones.positive
            : clamped >= 60
            ? tones.info
            : tones.warning);

    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: clamped ?? 0),
          duration: AppMotion.resolve(context, AppMotion.chart),
          curve: AppMotion.curve,
          builder: (context, animatedScore, _) {
            final ratio = clamped == null ? 0.0 : animatedScore / 100;
            return CustomPaint(
              painter: _ScoreRingPainter(
                ratio: ratio,
                hasValue: clamped != null,
                color: ringColor,
                trackColor: tones.sunken,
                strokeWidth: strokeWidth,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      clamped == null ? '--' : animatedScore.round().toString(),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: clamped == null ? tones.textMuted : ringColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tones.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.ratio,
    required this.hasValue,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double ratio;
  final bool hasValue;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final diameter = math.min(size.width, size.height) - strokeWidth;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: diameter,
      height: diameter,
    );
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    if (!hasValue) return;
    final sweep = math.max(math.pi * 2 * ratio, .08);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: .72)],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.hasValue != hasValue ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
