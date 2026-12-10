import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

/// 折线图和柱状图共用的一个点。
class ChartPoint {
  const ChartPoint({required this.date, required this.value, this.color});

  final DateTime date;
  final double value;
  final Color? color;
}

/// 体能 / 疲劳曲线上的一个点；没有数据的那天是 null。
class FormPoint {
  const FormPoint({required this.date, this.fitness, this.fatigue});

  final DateTime date;
  final double? fitness;
  final double? fatigue;
}

/// 配速标尺上的一段。
class PaceZoneMark {
  const PaceZoneMark({
    required this.letter,
    required this.fastSec,
    required this.slowSec,
  });

  /// 区间字母，E / M / T / A / I / R。
  final String letter;
  final double fastSec;
  final double slowSec;
}

/// 图表从主题里取的颜色和字号。轴标签不小于 12px，数字都是等宽的。
class ChartStyle {
  ChartStyle.of(BuildContext context)
    : tones = AppTones.of(context),
      label = _tabular(Theme.of(context).textTheme.labelSmall!),
      readout = _tabular(Theme.of(context).textTheme.labelLarge!);

  final AppTones tones;
  final TextStyle label;
  final TextStyle readout;

  static TextStyle _tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// 画图区域：左边留给纵轴数值，上边留给读数行，下边留给日期。
class ChartAxis {
  ChartAxis(Size size, {required this.left, double right = 0})
    : width = math.max(size.width - left - right, 1),
      height = math.max(size.height - top - bottom, 1);

  static const double top = 24;
  static const double bottom = 20;

  final double left;
  final double width;
  final double height;
}

class ChartFormatters {
  const ChartFormatters(this.value, this.date);

  final String Function(double value) value;
  final String Function(DateTime date) date;
}

String chartCompactValue(double value) {
  if (!value.isFinite) return '--';
  if (value.abs() >= 100) return value.round().toString();
  return value.toStringAsFixed(1);
}

List<double> spreadChartRange(List<double> values) {
  var low = values.fold<double>(double.infinity, math.min);
  var high = values.fold<double>(-double.infinity, math.max);
  if (high - low < .0001) {
    final pad = math.max(high.abs() * .1, 1);
    low -= pad;
    high += pad;
  }
  return [low, (low + high) / 2, high];
}

double measureChartText(String text, TextStyle style) => (TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout()).width;

void paintChartText(
  Canvas canvas,
  String text,
  Offset offset,
  TextStyle style, {
  TextAlign align = TextAlign.start,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final dx = switch (align) {
    TextAlign.end => offset.dx - painter.width,
    TextAlign.center => offset.dx - painter.width / 2,
    _ => offset.dx,
  };
  painter.paint(canvas, Offset(math.max(dx, 0), offset.dy));
}

/// 读数行：圆角胶囊标签，先是次要色的日期，再是主要色的数值。
void paintChartReadout(
  Canvas canvas,
  Offset offset,
  ChartStyle style,
  List<String> parts, {
  Color? accent,
}) {
  final painter = TextPainter(
    text: TextSpan(
      children: [
        TextSpan(
          text: parts.first,
          style: style.readout.copyWith(
            color: style.tones.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        for (final part in parts.skip(1))
          TextSpan(
            text: ' · $part',
            style: style.readout.copyWith(fontWeight: FontWeight.w600),
          ),
      ],
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final dotSpace = accent == null ? 0.0 : 10.0;
  final rect = Rect.fromLTWH(
    offset.dx,
    offset.dy,
    painter.width + 14 + dotSpace,
    painter.height + 4,
  );
  final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
  canvas.drawRRect(rrect, Paint()..color = style.tones.raised);
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = style.tones.hairlineStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
  if (accent != null) {
    canvas.drawCircle(
      Offset(rect.left + 8, rect.center.dy),
      3,
      Paint()..color = accent,
    );
  }
  painter.paint(canvas, Offset(rect.left + 7 + dotSpace, offset.dy + 2));
}

void paintChartTag(
  Canvas canvas,
  String text,
  Offset origin,
  double maxWidth,
  Color color,
  TextStyle baseStyle,
  AppTones tones,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: baseStyle.copyWith(color: color, fontWeight: FontWeight.w700),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final width = painter.width + 10;
  final height = painter.height + 4;
  final dx = origin.dx.clamp(0.0, math.max(0.0, maxWidth - width)).toDouble();
  final dy = origin.dy.clamp(0.0, double.infinity).toDouble();
  final rect = Rect.fromLTWH(dx, dy, width, height);
  final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));
  canvas.drawRRect(rrect, Paint()..color = color.withValues(alpha: .12));
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = color.withValues(alpha: .28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
  painter.paint(canvas, Offset(dx + 5, dy + 2));
}

double labelColumnWidth(Iterable<String> labels, TextStyle style) =>
    labels.fold<double>(
      0,
      (width, text) => math.max(width, measureChartText(text, style)),
    ) +
    8;

void paintChartGridLines(
  Canvas canvas,
  ChartAxis axis,
  List<double> values,
  double Function(double) y,
  String Function(double) format,
  ChartStyle style, {
  Color? lineColor,
}) {
  final paint = Paint()
    ..color = lineColor ?? style.tones.hairline
    ..strokeWidth = 1;
  for (final value in values) {
    final dy = (y(value) + .5).clamp(
      ChartAxis.top,
      ChartAxis.top + axis.height,
    );
    canvas.drawLine(
      Offset(axis.left, dy),
      Offset(axis.left + axis.width, dy),
      paint,
    );
    paintChartText(
      canvas,
      format(value),
      Offset(axis.left - 8, dy - 8),
      style.label,
      align: TextAlign.end,
    );
  }
}

Set<int> _xTicks(int count, double width) {
  if (count <= 1) return {0};
  final slots = width >= 640
      ? 6
      : width >= 480
      ? 5
      : width >= 340
      ? 4
      : width >= 220
      ? 3
      : 2;
  return {
    for (var slot = 0; slot < slots; slot++)
      (slot * (count - 1) ~/ (slots - 1)),
  };
}

void paintChartXLabels(
  Canvas canvas,
  ChartAxis axis,
  List<DateTime> dates,
  String Function(DateTime date) format,
  ChartStyle style, {
  bool barCenters = false,
}) {
  if (dates.isEmpty) return;
  final ticks = _xTicks(dates.length, axis.width);
  var nextStart = axis.left;
  final labels = {for (final index in ticks) index: format(dates[index])};
  final lastLabel = labels[dates.length - 1] ?? '';
  final lastWidth = measureChartText(lastLabel, style.label);
  final right = axis.left + axis.width;
  for (final index in ticks) {
    final label = labels[index]!;
    final width = measureChartText(label, style.label);
    final fraction = barCenters
        ? (index + .5) / dates.length
        : dates.length == 1
        ? .5
        : index / (dates.length - 1);
    final x = (axis.left + axis.width * fraction - width / 2)
        .clamp(axis.left, math.max(axis.left, right - width))
        .toDouble();
    final rightLimit = index == 0 || index == dates.length - 1
        ? right
        : right - lastWidth - 8;
    if (x < nextStart || x + width > rightLimit) continue;
    paintChartText(
      canvas,
      label,
      Offset(x, ChartAxis.top + axis.height + 4),
      style.label,
    );
    nextStart = x + width + 8;
  }
}

/// 一条从头描到尾的曲线；[smooth] 时用中点做控制点，不会有起伏过冲。
Path buildChartCurve(List<Offset> points, {bool smooth = true}) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  if (points.length < 3 || !smooth) {
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path;
  }
  for (var index = 1; index < points.length - 1; index++) {
    final current = points[index];
    final next = points[index + 1];
    path.quadraticBezierTo(
      current.dx,
      current.dy,
      (current.dx + next.dx) / 2,
      (current.dy + next.dy) / 2,
    );
  }
  path.lineTo(points.last.dx, points.last.dy);
  return path;
}

void paintDashedPath(Canvas canvas, Path source, Color color) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round;
  for (final metric in source.computeMetrics()) {
    var distance = 0.0;
    var visible = true;
    while (distance < metric.length) {
      final step = math.min(4.0, metric.length - distance);
      if (visible) {
        canvas.drawPath(metric.extractPath(distance, distance + step), paint);
      }
      distance += step;
      visible = !visible;
    }
  }
}

int chartIndexAt(double dx, ChartAxis axis, int count) {
  if (count <= 1) return 0;
  return ((dx - axis.left) / math.max(axis.width, 1) * (count - 1))
      .round()
      .clamp(0, count - 1);
}

double chartX(ChartAxis axis, int index, int count) => count <= 1
    ? axis.left + axis.width / 2
    : axis.left + axis.width * index / (count - 1);

void paintChartDot(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  Color ring,
) {
  canvas.drawCircle(center, radius + 2, Paint()..color = ring);
  canvas.drawCircle(center, radius, Paint()..color = color);
}

/// 图表共用的交互与描线状态，内含 [RepaintBoundary] 隔离重绘区域提升滚动性能。
mixin ChartMotion<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  int? _pinned;
  int? _hover;
  bool _focused = false;
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: AppMotion.chart,
  )..forward();

  int? get selected => _hover ?? _pinned;

  void _updatePinned(int? next, {bool fromPointer = true}) {
    if (next == _pinned && (fromPointer || _hover == null)) return;
    setState(() {
      _pinned = next;
      if (!fromPointer) _hover = null;
    });
    if (next != null && fromPointer) {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  void _updateHover(int? next) {
    if (next != _hover) setState(() => _hover = next);
  }

  @protected
  void syncAnimation(bool dataChanged) {
    if (dataChanged) {
      _pinned = null;
      _hover = null;
      if (AppMotion.enabled(context)) {
        _draw.forward(from: 0);
      } else {
        _draw.value = 1;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotion.enabled(context) && _draw.isAnimating) {
      _draw.stop();
      _draw.value = 1;
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  Widget chartSurface({
    required double height,
    required ChartAxis axis,
    required int count,
    required String Function(int index) describe,
    required CustomPainter Function(double progress, int? selected) painter,
  }) {
    final index = selected ?? count - 1;
    final l10n = AppLocalizations.of(context);
    void step(int delta) =>
        _updatePinned((index + delta).clamp(0, count - 1), fromPointer: false);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => step(1),
        const SingleActivator(LogicalKeyboardKey.home): () =>
            _updatePinned(0, fromPointer: false),
        const SingleActivator(LogicalKeyboardKey.end): () =>
            _updatePinned(count - 1, fromPointer: false),
      },
      child: Focus(
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: Semantics(
          container: true,
          label: l10n.chartReadout,
          value: describe(index),
          increasedValue: index < count - 1 ? describe(index + 1) : null,
          decreasedValue: index > 0 ? describe(index - 1) : null,
          onIncrease: index < count - 1 ? () => step(1) : null,
          onDecrease: index > 0 ? () => step(-1) : null,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: RepaintBoundary(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.controlRadius,
                  border: _focused
                      ? Border.all(
                          color: AppTones.of(context).accentInk,
                          width: 2,
                        )
                      : null,
                ),
                child: MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  onHover: (event) => _updateHover(
                    chartIndexAt(event.localPosition.dx, axis, count),
                  ),
                  onExit: (_) => _updateHover(null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: (details) {
                      final tapped = chartIndexAt(
                        details.localPosition.dx,
                        axis,
                        count,
                      );
                      _updatePinned(_pinned == tapped ? null : tapped);
                    },
                    onHorizontalDragUpdate: (details) => _updatePinned(
                      chartIndexAt(details.localPosition.dx, axis, count),
                    ),
                    child: AnimatedBuilder(
                      animation: _draw,
                      builder: (context, _) =>
                          CustomPaint(painter: painter(_draw.value, selected)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
