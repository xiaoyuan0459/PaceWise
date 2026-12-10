import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/widgets/charts/chart_common.dart';

/// 趋势折线：纵轴三档数值、横轴几个日期，上一期画成虚线。
class TrendLineChart extends StatefulWidget {
  const TrendLineChart({
    required this.points,
    this.previousPoints,
    this.dots,
    this.pointColors,
    this.height = 168,
    this.color,
    this.valueFormatter,
    this.axisLabelFormatter,
    this.smooth = false,
    this.invertY = false,
    super.key,
  });

  final List<ChartPoint> points;
  final List<ChartPoint>? previousPoints;
  final List<ChartPoint>? dots;
  final List<Color?>? pointColors;
  final double height;
  final Color? color;
  final String Function(double value)? valueFormatter;
  final String Function(DateTime date)? axisLabelFormatter;
  final bool smooth;
  final bool invertY;

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart>
    with
        SingleTickerProviderStateMixin<TrendLineChart>,
        ChartMotion<TrendLineChart> {
  @override
  void didUpdateWidget(covariant TrendLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncAnimation(
      !identical(oldWidget.points, widget.points) ||
          !identical(oldWidget.previousPoints, widget.previousPoints) ||
          !identical(oldWidget.dots, widget.dots) ||
          !identical(oldWidget.pointColors, widget.pointColors),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.length < 2) return SizedBox(height: widget.height);
    final style = ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _LinePainter painter() => _LinePainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
        );
        return chartSurface(
          height: widget.height,
          axis: painter().axis,
          count: widget.points.length,
          describe: (index) {
            final point = widget.points[index];
            final date = (widget.axisLabelFormatter ?? formatShortDate)(
              point.date,
            );
            final value = (widget.valueFormatter ?? chartCompactValue)(
              point.value,
            );
            return '$date · $value';
          },
          painter: (progress, selected) => painter()
            ..progress = progress
            ..selected = selected,
        );
      },
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.widget, required this.style, required this.size})
    : lineColor = widget.color ?? style.tones.accent,
      formatters = ChartFormatters(
        widget.valueFormatter ?? chartCompactValue,
        widget.axisLabelFormatter ?? formatShortDate,
      ) {
    axis = ChartAxis(
      size,
      left: labelColumnWidth(_yValues.map(formatters.value), style.label),
    );
  }

  final TrendLineChart widget;
  final ChartStyle style;
  final Size size;
  final Color lineColor;
  final ChartFormatters formatters;
  late final ChartAxis axis;

  double progress = 1;
  int? selected;

  List<double> get _values {
    final first = widget.points.first.date;
    final last = widget.points.last.date;
    return [
      for (final point in widget.points) point.value,
      for (final point in widget.previousPoints ?? const <ChartPoint>[])
        point.value,
      for (final dot in widget.dots ?? const <ChartPoint>[])
        if (!dot.date.isBefore(first) && !dot.date.isAfter(last)) dot.value,
    ];
  }

  late final List<double> _yValues = spreadChartRange(_values);

  double _y(double value) {
    final low = _yValues.first;
    final high = _yValues.last;
    final ratio = widget.invertY
        ? (value - low) / (high - low)
        : (high - value) / (high - low);
    return ChartAxis.top + ratio * axis.height;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = AppMotion.curve.transform(progress);
    final low = _yValues.first;
    final high = _yValues.last;

    paintChartGridLines(
      canvas,
      axis,
      [high, _yValues[1], low],
      _y,
      formatters.value,
      style,
    );
    paintChartXLabels(
      canvas,
      axis,
      [for (final point in widget.points) point.date],
      formatters.date,
      style,
    );

    final points = [
      for (var index = 0; index < widget.points.length; index++)
        Offset(
          chartX(axis, index, widget.points.length),
          _y(widget.points[index].value),
        ),
    ];
    final previous = widget.previousPoints ?? const <ChartPoint>[];
    final previousPoints = [
      for (var index = 0; index < previous.length; index++)
        Offset(chartX(axis, index, previous.length), _y(previous[index].value)),
    ];

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        axis.left - 4,
        ChartAxis.top - 5,
        axis.width * t + 8,
        axis.height + 10,
      ),
    );
    if (previousPoints.length > 1) {
      paintDashedPath(
        canvas,
        buildChartCurve(previousPoints, smooth: widget.smooth),
        style.tones.textSecondary.withValues(alpha: .55),
      );
    }
    final first = widget.points.first.date;
    final last = widget.points.last.date;
    final span = last.difference(first).inSeconds;
    for (final dot in widget.dots ?? const <ChartPoint>[]) {
      if (span <= 0) break;
      final ratio = dot.date.difference(first).inSeconds / span;
      if (ratio < 0 || ratio > 1) continue;
      canvas.drawCircle(
        Offset(axis.left + axis.width * ratio, _y(dot.value)),
        3,
        Paint()..color = (dot.color ?? lineColor).withValues(alpha: .45),
      );
    }
    final linePath = buildChartCurve(points, smooth: widget.smooth);
    if (points.length > 1) {
      final base = ChartAxis.top + axis.height;
      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, base)
        ..lineTo(points.first.dx, base)
        ..close();
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withValues(alpha: .22),
                  lineColor.withValues(alpha: .01),
                ],
              ).createShader(
                Rect.fromLTWH(
                  axis.left,
                  ChartAxis.top,
                  axis.width,
                  axis.height,
                ),
              ),
      );
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final pointColors = widget.pointColors;
    if (pointColors != null) {
      for (
        var index = 0;
        index < points.length && index < pointColors.length;
        index++
      ) {
        final color = pointColors[index];
        if (color != null) {
          canvas.drawCircle(points[index], 2.5, Paint()..color = color);
        }
      }
    }
    canvas.restore();

    if (t > .95) {
      paintChartDot(canvas, points.last, 3.8, lineColor, style.tones.card);
    }

    final index = selected;
    if (index != null && index >= 0 && index < points.length) {
      final point = points[index];
      canvas.drawLine(
        Offset(point.dx, ChartAxis.top),
        Offset(point.dx, ChartAxis.top + axis.height),
        Paint()
          ..color = lineColor.withValues(alpha: .35)
          ..strokeWidth = 1.2,
      );
      paintChartDot(canvas, point, 4.5, lineColor, style.tones.card);
      paintChartReadout(canvas, Offset(axis.left, 0), style, [
        formatters.date(widget.points[index].date),
        formatters.value(widget.points[index].value),
      ], accent: lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.widget.points != widget.points ||
      oldDelegate.widget.previousPoints != widget.previousPoints ||
      oldDelegate.widget.dots != widget.dots ||
      oldDelegate.widget.pointColors != widget.pointColors ||
      oldDelegate.widget.invertY != widget.invertY ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected;
}

/// 柱状图：软底轨道胶囊与平滑升起柱体，带点击读数标签。
class TrendBarChart extends StatefulWidget {
  const TrendBarChart({
    required this.points,
    this.height = 168,
    this.color,
    this.valueFormatter,
    this.axisLabelFormatter,
    super.key,
  });

  final List<ChartPoint> points;
  final double height;
  final Color? color;
  final String Function(double value)? valueFormatter;
  final String Function(DateTime date)? axisLabelFormatter;

  @override
  State<TrendBarChart> createState() => _TrendBarChartState();
}

class _TrendBarChartState extends State<TrendBarChart>
    with
        SingleTickerProviderStateMixin<TrendBarChart>,
        ChartMotion<TrendBarChart> {
  @override
  void didUpdateWidget(covariant TrendBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncAnimation(!identical(oldWidget.points, widget.points));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return SizedBox(height: widget.height);
    final style = ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _BarPainter painter() => _BarPainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
        );
        return chartSurface(
          height: widget.height,
          axis: painter().axis,
          count: widget.points.length,
          describe: (index) {
            final point = widget.points[index];
            final date = (widget.axisLabelFormatter ?? formatShortDate)(
              point.date,
            );
            final value = (widget.valueFormatter ?? chartCompactValue)(
              point.value,
            );
            return '$date · $value';
          },
          painter: (progress, selected) => painter()
            ..progress = progress
            ..selected = selected,
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.widget, required this.style, required this.size})
    : formatters = ChartFormatters(
        widget.valueFormatter ?? chartCompactValue,
        widget.axisLabelFormatter ?? formatShortDate,
      ) {
    final top = widget.points.fold<double>(
      0,
      (current, point) => math.max(current, point.value),
    );
    maxValue = top <= 0 ? 1 : top;
    axis = ChartAxis(
      size,
      left: labelColumnWidth([
        formatters.value(maxValue),
        formatters.value(maxValue / 2),
      ], style.label),
    );
  }

  final TrendBarChart widget;
  final ChartStyle style;
  final Size size;
  final ChartFormatters formatters;
  late final ChartAxis axis;
  late final double maxValue;

  double progress = 1;
  int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = AppMotion.curve.transform(progress);
    final base = ChartAxis.top + axis.height;
    paintChartGridLines(
      canvas,
      axis,
      [maxValue, maxValue / 2],
      (value) => base - value / maxValue * axis.height,
      formatters.value,
      style,
    );
    paintChartXLabels(
      canvas,
      axis,
      [for (final point in widget.points) point.date],
      formatters.date,
      style,
      barCenters: true,
    );

    final count = widget.points.length;
    final slot = axis.width / count;
    final barWidth = (slot * .56).clamp(2.0, 22.0);
    canvas.drawLine(
      Offset(axis.left, base),
      Offset(axis.left + axis.width, base),
      Paint()..color = style.tones.hairlineStrong,
    );
    final defaultColor = widget.color ?? style.tones.accent;
    final trackPaint = Paint()
      ..color = style.tones.sunken.withValues(alpha: .62);
    final radius = Radius.circular(math.min(6, barWidth / 2));
    for (var index = 0; index < count; index++) {
      final centerX = axis.left + slot * (index + .5);
      if (barWidth >= 4) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              centerX - barWidth / 2,
              ChartAxis.top,
              barWidth,
              axis.height,
            ),
            radius,
          ),
          trackPaint,
        );
      }
      final point = widget.points[index];
      if (point.value <= 0) continue;
      final full = math.max(point.value / maxValue * axis.height, 2.0);
      final grown = ((t * 1.3 - index / count * .3).clamp(0.0, 1.0)).toDouble();
      final height = full * AppMotion.curve.transform(grown);
      final barColor = point.color ?? defaultColor;
      final barRect = Rect.fromLTWH(
        centerX - barWidth / 2,
        base - height,
        barWidth,
        height,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(barRect, topLeft: radius, topRight: radius),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [barColor, barColor.withValues(alpha: .74)],
          ).createShader(barRect),
      );
    }

    final index = selected;
    if (index != null && index >= 0 && index < count) {
      final centerX = axis.left + slot * (index + .5);
      final barColor = widget.points[index].color ?? defaultColor;
      canvas.drawLine(
        Offset(centerX, ChartAxis.top),
        Offset(centerX, base),
        Paint()..color = barColor.withValues(alpha: .35),
      );
      paintChartReadout(canvas, Offset(axis.left, 0), style, [
        formatters.date(widget.points[index].date),
        formatters.value(widget.points[index].value),
      ], accent: barColor);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter oldDelegate) =>
      oldDelegate.widget.points != widget.points ||
      oldDelegate.widget.color != widget.color ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected;
}
