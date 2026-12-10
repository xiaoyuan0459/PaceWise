import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/widgets/charts/chart_common.dart';

/// 一排细刻度，每个刻度是一天：实心代表这天达标。
class RecoveryTickStrip extends StatelessWidget {
  const RecoveryTickStrip({required this.days, this.height = 28, super.key});

  final List<bool?> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _TicksPainter([
            for (final day in days)
              switch (day) {
                true => tones.positive,
                false => tones.textPrimary.withValues(alpha: .22),
                null => tones.hairline,
              },
          ]),
        ),
      ),
    );
  }
}

/// 倒计时用的刻度：已经过去的日子填满，剩下的留空，最后一格是比赛日。
class DayTicks extends StatelessWidget {
  const DayTicks({
    required this.remaining,
    this.total = 56,
    this.height = 8,
    super.key,
  });

  final int remaining;
  final int total;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final left = remaining.clamp(0, total);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _TicksPainter([
            for (var index = 0; index < total; index++)
              index == total - 1
                  ? tones.accent
                  : index < total - left
                  ? tones.textPrimary.withValues(alpha: .32)
                  : tones.sunken,
          ]),
        ),
      ),
    );
  }
}

class _TicksPainter extends CustomPainter {
  const _TicksPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty || size.isEmpty) return;
    const gap = 2.0;
    final width = ((size.width - (colors.length - 1) * gap) / colors.length)
        .clamp(1.0, 8.0);
    for (var index = 0; index < colors.length; index++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(index * (width + gap), 0, width, size.height),
          const Radius.circular(1),
        ),
        Paint()..color = colors[index],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TicksPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

/// 配速标尺：E 到 R 六段，游标顺滑滑入当前所在段且悬停在色条上方不遮挡文字。
class PaceRuler extends StatelessWidget {
  const PaceRuler({
    required this.zones,
    this.markerSec,
    this.valueFormatter = formatPace,
    super.key,
  });

  final List<PaceZoneMark> zones;
  final double? markerSec;
  final String Function(double sec) valueFormatter;

  static const double _barTop = 18;
  static const double _barHeight = 26;

  @override
  Widget build(BuildContext context) {
    final style = ChartStyle.of(context);
    final targetMarker = markerSec == null || zones.isEmpty
        ? null
        : _markerPosition(zones, markerSec!);
    final activeIndex = zones.indexWhere(
      (zone) =>
          markerSec != null &&
          markerSec! <= zone.slowSec &&
          markerSec! >= zone.fastSec,
    );
    return SizedBox(
      height: _barTop + _barHeight + 22,
      width: double.infinity,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: targetMarker ?? 0),
          duration: AppMotion.resolve(context, AppMotion.chart),
          curve: AppMotion.curve,
          builder: (context, animatedMarker, _) => CustomPaint(
            painter: _RulerPainter(
              labels: [for (final zone in zones) zone.letter],
              segmentColors: [
                for (var index = 0; index < zones.length; index++)
                  AppPalette.zone(context, index),
              ],
              boundaries: [
                for (final zone in zones) zone.slowSec,
                zones.last.fastSec,
              ],
              active: activeIndex,
              marker: targetMarker == null ? null : animatedMarker,
              format: valueFormatter,
              style: style,
            ),
          ),
        ),
      ),
    );
  }

  double _markerPosition(List<PaceZoneMark> zones, double sec) {
    final count = zones.length;
    for (var index = 0; index < count; index++) {
      final zone = zones[index];
      final span = zone.slowSec - zone.fastSec;
      if (span <= 0) continue;
      final within = index == count - 1
          ? sec <= zone.slowSec
          : sec <= zone.slowSec && sec >= zone.fastSec;
      if (!within) continue;
      final offset = ((zone.slowSec - sec) / span).clamp(0.0, 1.0);
      return (index + offset) / count;
    }
    return 0;
  }
}

/// 跑力水平量表：五段按运动色阶着色，当前那一段饱满高亮，游标平滑滑入对应位置。
class PowerScale extends StatelessWidget {
  const PowerScale({
    required this.value,
    required this.labels,
    this.min = 20,
    this.max = 70,
    super.key,
  });

  final double? value;
  final List<String> labels;
  final double min;
  final double max;

  @override
  Widget build(BuildContext context) {
    final style = ChartStyle.of(context);
    final ratio = value == null
        ? null
        : ((value! - min) / (max - min)).clamp(0.0, 1.0);
    final activeIndex = ratio == null
        ? -1
        : (ratio * labels.length).floor().clamp(0, labels.length - 1);
    return SizedBox(
      height: PaceRuler._barTop + PaceRuler._barHeight + 22,
      width: double.infinity,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio ?? 0),
          duration: AppMotion.resolve(context, AppMotion.chart),
          curve: AppMotion.curve,
          builder: (context, animatedRatio, _) => CustomPaint(
            painter: _RulerPainter(
              labels: labels,
              segmentColors: [
                for (var index = 0; index < labels.length; index++)
                  AppPalette.level(context, index),
              ],
              boundaries: const [],
              active: activeIndex,
              marker: ratio == null ? null : animatedRatio,
              format: (_) => '',
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.labels,
    required this.boundaries,
    required this.active,
    required this.marker,
    required this.format,
    required this.style,
    this.segmentColors,
  });

  final List<String> labels;
  final List<Color>? segmentColors;
  final List<double> boundaries;
  final int active;
  final double? marker;
  final String Function(double value) format;
  final ChartStyle style;

  static const double _top = PaceRuler._barTop;
  static const double _height = PaceRuler._barHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final tones = style.tones;
    final count = labels.length;
    if (count == 0) return;
    final hasBoundaries = boundaries.length == count + 1;
    const gap = 3.0;
    final segment = (size.width - (count - 1) * gap) / count;
    for (var index = 0; index < count; index++) {
      final rect = Rect.fromLTWH(
        index * (segment + gap),
        _top,
        segment,
        _height,
      );
      final isActive = index == active;
      final segColor = segmentColors != null && index < segmentColors!.length
          ? segmentColors![index]
          : tones.accent;
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      final fillColor = isActive
          ? segColor
          : segColor.withValues(alpha: tones.isDark ? .20 : .15);
      canvas.drawRRect(rrect, Paint()..color = fillColor);
      if (!isActive) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = segColor.withValues(alpha: .28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
      final activeTextColor = segColor.computeLuminance() > .56
          ? const Color(0xFF141820)
          : Colors.white;
      paintChartText(
        canvas,
        labels[index],
        Offset(rect.center.dx, rect.center.dy - 7),
        style.label.copyWith(
          color: isActive ? activeTextColor : tones.textPrimary,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
        ),
        align: TextAlign.center,
      );
    }
    if (hasBoundaries) {
      for (var index = 0; index <= count; index++) {
        final x = index == count
            ? size.width
            : index * (segment + gap) - gap / 2;
        paintChartText(
          canvas,
          format(boundaries[index]),
          Offset(x, _top + _height + 4),
          style.label,
          align: index == 0
              ? TextAlign.start
              : index == count
              ? TextAlign.end
              : TextAlign.center,
        );
      }
    }
    final mark = marker;
    if (mark != null) {
      final double x = (mark * size.width)
          .clamp(6.0, math.max(6.0, size.width - 6.0))
          .toDouble();
      final pinColor =
          active >= 0 && segmentColors != null && active < segmentColors!.length
          ? segmentColors![active]
          : tones.accent;
      canvas.drawPath(
        Path()
          ..moveTo(x - 5.5, 4)
          ..lineTo(x + 5.5, 4)
          ..lineTo(x, _top - 2)
          ..close(),
        Paint()..color = pinColor,
      );
      canvas.drawLine(
        Offset(x, _top - 1),
        Offset(x, _top + 3),
        Paint()
          ..color = tones.card
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) =>
      oldDelegate.labels != labels ||
      oldDelegate.segmentColors != segmentColors ||
      oldDelegate.boundaries != boundaries ||
      oldDelegate.active != active ||
      oldDelegate.marker != marker;
}
