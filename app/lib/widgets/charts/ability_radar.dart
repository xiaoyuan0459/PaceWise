import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';

class AbilityAxis {
  const AbilityAxis({
    required this.label,
    required this.color,
    this.normalized,
    this.score,
  });

  final String label;
  final Color color;
  final double? normalized;
  final double? score;
}

/// 五维跑力雷达图：平滑外扩动画、`RepaintBoundary` 缓存重绘与可选中心跑力徽章。
class AbilityRadarChart extends StatelessWidget {
  const AbilityRadarChart({
    required this.axes,
    this.size = 216,
    this.centerValue,
    this.centerCaption,
    this.compact = false,
    super.key,
  });

  final List<AbilityAxis> axes;
  final double size;
  final String? centerValue;
  final String? centerCaption;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final labelPadding = compact ? 18.0 : 62.0;
    final totalWidth = size + labelPadding * 2;
    final totalHeight = size + (compact ? 20.0 : 58.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.resolve(context, AppMotion.chart),
      curve: AppMotion.curve,
      builder: (context, progress, _) => SizedBox(
        width: totalWidth,
        height: totalHeight,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(totalWidth, totalHeight),
            painter: _AbilityRadarPainter(
              axes: axes,
              progress: progress,
              compact: compact,
              tones: tones,
              labelStyle: Theme.of(context).textTheme.labelMedium,
              centerValue: centerValue,
              centerStyle:
                  (compact
                          ? Theme.of(context).textTheme.titleMedium
                          : Theme.of(context).textTheme.headlineSmall)
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tones.accentInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AbilityRadarPainter extends CustomPainter {
  _AbilityRadarPainter({
    required this.axes,
    required this.progress,
    required this.compact,
    required this.tones,
    required this.labelStyle,
    this.centerValue,
    this.centerStyle,
  });

  final List<AbilityAxis> axes;
  final double progress;
  final bool compact;
  final AppTones tones;
  final TextStyle? labelStyle;
  final String? centerValue;
  final TextStyle? centerStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final count = axes.length;
    if (count < 3) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2 - (compact ? 10 : 38))
        .clamp(24.0, 200.0);

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tones.hairlineStrong.withValues(alpha: .45);
    final spokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tones.hairline;

    Offset pointAt(int index, double r) {
      final angle = -math.pi / 2 + 2 * math.pi * index / count;
      return Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
    }

    // 四圈五边形参考网。
    for (final ring in const [0.25, 0.5, 0.75, 1.0]) {
      final path = Path();
      for (var i = 0; i < count; i++) {
        final pt = pointAt(i, radius * ring);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < count; i++) {
      canvas.drawLine(center, pointAt(i, radius), spokePaint);
    }

    final polygon = Path();
    final points = <Offset>[];
    final hasAny = axes.any((a) => a.normalized != null);
    for (var i = 0; i < count; i++) {
      final targetNorm = (axes[i].normalized ?? 0.14).clamp(0.12, 1.0);
      final animatedNorm = targetNorm * progress;
      final pt = pointAt(i, radius * animatedNorm);
      points.add(pt);
      if (i == 0) {
        polygon.moveTo(pt.dx, pt.dy);
      } else {
        polygon.lineTo(pt.dx, pt.dy);
      }
    }
    polygon.close();

    if (hasAny) {
      canvas.drawPath(
        polygon,
        Paint()
          ..style = PaintingStyle.fill
          ..shader = RadialGradient(
            colors: [
              tones.accent.withValues(alpha: tones.isDark ? .38 : .28),
              tones.info.withValues(alpha: tones.isDark ? .18 : .14),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      canvas.drawPath(
        polygon,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 1.8 : 2.3
          ..strokeJoin = StrokeJoin.round
          ..color = tones.accent,
      );
    }

    for (var i = 0; i < count; i++) {
      final pt = points[i];
      final measured = axes[i].normalized != null;
      final color = measured ? axes[i].color : tones.textMuted;
      canvas.drawCircle(pt, compact ? 2.6 : 4.0, Paint()..color = tones.card);
      canvas.drawCircle(pt, compact ? 2.2 : 3.4, Paint()..color = color);

      if (!compact) {
        final angle = -math.pi / 2 + 2 * math.pi * i / count;
        final labelAnchor = Offset(
          center.dx + (radius + 16) * math.cos(angle),
          center.dy + (radius + 16) * math.sin(angle),
        );
        final scoreText = axes[i].score == null
            ? ''
            : ' ${axes[i].score!.round()}';
        final painter = TextPainter(
          text: TextSpan(
            children: [
              TextSpan(
                text: axes[i].label,
                style: labelStyle?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tones.textPrimary,
                ),
              ),
              if (scoreText.isNotEmpty)
                TextSpan(
                  text: scoreText,
                  style: labelStyle?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: axes[i].color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 112);

        final cosA = math.cos(angle);
        final sinA = math.sin(angle);
        final dx = cosA.abs() < 0.2
            ? labelAnchor.dx - painter.width / 2
            : cosA > 0
            ? labelAnchor.dx
            : labelAnchor.dx - painter.width;
        final dy = sinA < -0.5
            ? labelAnchor.dy - painter.height
            : sinA > 0.5
            ? labelAnchor.dy
            : labelAnchor.dy - painter.height / 2;
        painter.paint(
          canvas,
          Offset(
            dx.clamp(0.0, size.width - painter.width),
            dy.clamp(0.0, size.height - painter.height),
          ),
        );
      }
    }
    if (centerValue != null) {
      canvas.drawCircle(
        center,
        compact ? 22 : 28,
        Paint()..color = tones.card.withValues(alpha: .78),
      );
      final centerPainter = TextPainter(
        text: TextSpan(text: centerValue, style: centerStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      centerPainter.paint(
        canvas,
        center - Offset(centerPainter.width / 2, centerPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AbilityRadarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.axes != axes ||
      oldDelegate.compact != compact ||
      oldDelegate.tones != tones ||
      oldDelegate.centerValue != centerValue;
}
