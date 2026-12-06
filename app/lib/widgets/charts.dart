import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';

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

// ---------------------------------------------------------------------------
// 共用的画法
// ---------------------------------------------------------------------------

/// 图表从主题里取的颜色和字号。轴标签不小于 12px，数字都是等宽的。
class _ChartStyle {
  _ChartStyle.of(BuildContext context)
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
/// [right] 留给曲线末端的数值。
class _Axis {
  _Axis(Size size, {required this.left, double right = 0})
    : width = math.max(size.width - left - right, 1),
      height = math.max(size.height - top - bottom, 1);

  static const double top = 24;
  static const double bottom = 20;

  final double left;
  final double width;
  final double height;
}

double _measure(String text, TextStyle style) => (TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout()).width;

void _text(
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

/// 读数行：先是次要色的日期，再是主要色的数值。
void _readout(
  Canvas canvas,
  Offset offset,
  _ChartStyle style,
  List<String> parts,
) {
  final painter = TextPainter(
    text: TextSpan(
      children: [
        TextSpan(
          text: parts.first,
          style: style.readout.copyWith(color: style.tones.textSecondary),
        ),
        for (final part in parts.skip(1))
          TextSpan(text: ' · $part', style: style.readout),
      ],
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  painter.paint(canvas, offset);
}

/// 纵轴数值那一列要多宽。
double _labelColumn(Iterable<String> labels, TextStyle style) =>
    labels.fold<double>(
      0,
      (width, text) => math.max(width, _measure(text, style)),
    ) +
    8;

void _gridLines(
  Canvas canvas,
  _Axis axis,
  List<double> values,
  double Function(double) y,
  String Function(double) format,
  _ChartStyle style, {
  Color? lineColor,
}) {
  final paint = Paint()
    ..color = lineColor ?? style.tones.hairline
    ..strokeWidth = 1;
  for (final value in values) {
    final dy = (y(value) + .5).clamp(_Axis.top, _Axis.top + axis.height);
    canvas.drawLine(
      Offset(axis.left, dy),
      Offset(axis.left + axis.width, dy),
      paint,
    );
    _text(
      canvas,
      format(value),
      Offset(axis.left - 8, dy - 8),
      style.label,
      align: TextAlign.end,
    );
  }
}

/// 横轴放几个日期：宽了多放，窄了只留首尾。
Set<int> _ticks(int count, double width) {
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

void _xLabels(
  Canvas canvas,
  _Axis axis,
  List<DateTime> dates,
  String Function(DateTime date) format,
  _ChartStyle style,
) {
  final ticks = _ticks(dates.length, axis.width);
  TextAlign align(int index) => index == 0
      ? TextAlign.start
      : index == dates.length - 1
      ? TextAlign.end
      : TextAlign.center;
  for (final index in ticks) {
    final x = dates.length == 1
        ? axis.left
        : axis.left + axis.width * index / (dates.length - 1);
    _text(
      canvas,
      format(dates[index]),
      Offset(x, _Axis.top + axis.height + 4),
      style.label,
      align: align(index),
    );
  }
}

/// 一条从头描到尾的曲线；[smooth] 时用中点做控制点，不会有起伏过冲。
Path _curve(List<Offset> points, {bool smooth = true}) {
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

/// 虚线：上一期的对照线用。
void _dash(Canvas canvas, Path source, Color color) {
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

/// 指针位置换算成第几个点。
int _indexAt(double dx, _Axis axis, int count) {
  if (count <= 1) return 0;
  return ((dx - axis.left) / math.max(axis.width, 1) * (count - 1))
      .round()
      .clamp(0, count - 1);
}

double _x(_Axis axis, int index, int count) => count <= 1
    ? axis.left + axis.width / 2
    : axis.left + axis.width * index / (count - 1);

void _dot(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  Color ring,
) {
  canvas.drawCircle(center, radius + 2, Paint()..color = ring);
  canvas.drawCircle(center, radius, Paint()..color = color);
}

/// 图表共用的状态：第一次出现时描一次线，鼠标悬停或手指点按选中一个点。
mixin _ChartMotion<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  int? _pinned;
  int? _hover;
  late final AnimationController _draw =
      AnimationController(vsync: this, duration: AppMotion.chart)
        ..addListener(_tick)
        ..forward();

  int? get selected => _hover ?? _pinned;

  void _tick() => setState(() {});

  /// 数据换了就重新描一遍线。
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

  Widget surface({
    required double height,
    required _Axis axis,
    required int count,
    required CustomPainter Function(double progress, int? selected) painter,
  }) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: MouseRegion(
        onHover: (event) => setState(() {
          _hover = _indexAt(event.localPosition.dx, axis, count);
        }),
        onExit: (_) => setState(() => _hover = null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => setState(() {
            final index = _indexAt(details.localPosition.dx, axis, count);
            _pinned = _pinned == index ? null : index;
          }),
          onPanUpdate: (details) => setState(() {
            _pinned = _indexAt(details.localPosition.dx, axis, count);
          }),
          child: AnimatedBuilder(
            animation: _draw,
            builder: (context, _) =>
                CustomPaint(painter: painter(_draw.value, selected)),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 折线图
// ---------------------------------------------------------------------------

/// 趋势折线：纵轴三档数值、横轴几个日期，上一期画成虚线。
///
/// 鼠标悬停或点按可以读出某一天；传入 [dots] 时把单次训练的即时值叠成散点。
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

  /// 上一期，按同样的横向位置叠在本期下面。
  final List<ChartPoint>? previousPoints;
  final List<ChartPoint>? dots;

  /// 与 [points] 一一对应的点颜色；用于区分热身、主课和放松。
  final List<Color?>? pointColors;
  final double height;
  final Color? color;
  final String Function(double value)? valueFormatter;
  final String Function(DateTime date)? axisLabelFormatter;
  final bool smooth;

  /// 数值越小越靠上，用于配速、完赛时间等“越低越好”的指标。
  final bool invertY;

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart>
    with
        SingleTickerProviderStateMixin<TrendLineChart>,
        _ChartMotion<TrendLineChart> {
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
    final style = _ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = _LinePainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
        );
        return surface(
          height: widget.height,
          axis: painter.axis,
          count: widget.points.length,
          painter: (progress, selected) => painter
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
      formatters = _Formatters(
        widget.valueFormatter ?? _compact,
        widget.axisLabelFormatter ?? formatShortDate,
      ) {
    axis = _Axis(
      size,
      left: _labelColumn(_yValues.map(formatters.value), style.label),
    );
  }

  final TrendLineChart widget;
  final _ChartStyle style;
  final Size size;
  final Color lineColor;
  final _Formatters formatters;
  late final _Axis axis;

  double progress = 1;
  int? selected;

  List<double> get _values => [
    for (final point in widget.points) point.value,
    for (final point in widget.previousPoints ?? const <ChartPoint>[])
      point.value,
  ];

  late final List<double> _yValues = _spread(_values);

  /// 最小值和最大值；相差太小的时候撑开一点，免得画成一条贴边的直线。
  static List<double> _spread(List<double> values) {
    var low = values.fold<double>(double.infinity, math.min);
    var high = values.fold<double>(-double.infinity, math.max);
    if (high - low < .0001) {
      final pad = math.max(high.abs() * .1, 1);
      low -= pad;
      high += pad;
    }
    return [low, (low + high) / 2, high];
  }

  double _y(double value) {
    final low = _yValues.first;
    final high = _yValues.last;
    final ratio = widget.invertY
        ? (value - low) / (high - low)
        : (high - value) / (high - low);
    return _Axis.top + ratio * axis.height;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = AppMotion.curve.transform(progress);
    final low = _yValues.first;
    final high = _yValues.last;

    _gridLines(
      canvas,
      axis,
      [high, _yValues[1], low],
      _y,
      formatters.value,
      style,
    );
    _xLabels(
      canvas,
      axis,
      [for (final point in widget.points) point.date],
      formatters.date,
      style,
    );

    final points = [
      for (var index = 0; index < widget.points.length; index++)
        Offset(
          _x(axis, index, widget.points.length),
          _y(widget.points[index].value),
        ),
    ];
    final previous = widget.previousPoints ?? const <ChartPoint>[];
    final previousPoints = [
      for (var index = 0; index < previous.length; index++)
        Offset(_x(axis, index, previous.length), _y(previous[index].value)),
    ];

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(axis.left, 0, axis.width * t + 1, size.height),
    );
    if (previousPoints.length > 1) {
      _dash(
        canvas,
        _curve(previousPoints, smooth: widget.smooth),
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
    canvas.drawPath(
      _curve(points, smooth: widget.smooth),
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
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

    if (t > .95) _dot(canvas, points.last, 3.5, lineColor, style.tones.card);

    final index = selected;
    if (index != null && index >= 0 && index < points.length) {
      final point = points[index];
      canvas.drawLine(
        Offset(point.dx, _Axis.top),
        Offset(point.dx, _Axis.top + axis.height),
        Paint()
          ..color = style.tones.textPrimary.withValues(alpha: .28)
          ..strokeWidth = 1,
      );
      _dot(canvas, point, 4, lineColor, style.tones.card);
      _readout(canvas, Offset(axis.left, 0), style, [
        formatters.date(widget.points[index].date),
        formatters.value(widget.points[index].value),
      ]);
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

// ---------------------------------------------------------------------------
// 柱状图
// ---------------------------------------------------------------------------

/// 趋势柱状图。逐根指定颜色时每种颜色代表一个含义，比如负荷的轻 / 中 / 重。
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

  /// 不指定颜色时用文字色的淡阶，不抢主图的注意力。
  final Color? color;
  final String Function(double value)? valueFormatter;
  final String Function(DateTime date)? axisLabelFormatter;

  @override
  State<TrendBarChart> createState() => _TrendBarChartState();
}

class _TrendBarChartState extends State<TrendBarChart>
    with
        SingleTickerProviderStateMixin<TrendBarChart>,
        _ChartMotion<TrendBarChart> {
  @override
  void didUpdateWidget(covariant TrendBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncAnimation(!identical(oldWidget.points, widget.points));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return SizedBox(height: widget.height);
    final style = _ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = _BarPainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
        );
        return surface(
          height: widget.height,
          axis: painter.axis,
          count: widget.points.length,
          painter: (progress, selected) => painter
            ..progress = progress
            ..selected = selected,
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.widget, required this.style, required this.size})
    : formatters = _Formatters(
        widget.valueFormatter ?? _compact,
        widget.axisLabelFormatter ?? formatShortDate,
      ) {
    final top = widget.points.fold<double>(
      0,
      (current, point) => math.max(current, point.value),
    );
    maxValue = top <= 0 ? 1 : top;
    axis = _Axis(
      size,
      left: _labelColumn([
        formatters.value(maxValue),
        formatters.value(maxValue / 2),
      ], style.label),
    );
  }

  final TrendBarChart widget;
  final _ChartStyle style;
  final Size size;
  final _Formatters formatters;
  late final _Axis axis;
  late final double maxValue;

  double progress = 1;
  int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final t = AppMotion.curve.transform(progress);
    final base = _Axis.top + axis.height;
    _gridLines(
      canvas,
      axis,
      [maxValue, maxValue / 2],
      (value) => base - value / maxValue * axis.height,
      formatters.value,
      style,
    );
    _xLabels(
      canvas,
      axis,
      [for (final point in widget.points) point.date],
      formatters.date,
      style,
    );

    final count = widget.points.length;
    final slot = axis.width / count;
    final barWidth = (slot * .6).clamp(2.0, 14.0);
    final defaultColor =
        widget.color ?? style.tones.textSecondary.withValues(alpha: .45);
    for (var index = 0; index < count; index++) {
      final point = widget.points[index];
      if (point.value <= 0) continue;
      final full = math.max(point.value / maxValue * axis.height, 1.5);
      final grown = ((t * 1.3 - index / count * .3).clamp(0.0, 1.0)).toDouble();
      final height = full * AppMotion.curve.transform(grown);
      final centerX = axis.left + slot * (index + .5);
      final radius = Radius.circular(math.min(2, barWidth / 2));
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            centerX - barWidth / 2,
            base - height,
            barWidth,
            height,
          ),
          topLeft: radius,
          topRight: radius,
        ),
        Paint()..color = point.color ?? defaultColor,
      );
    }

    final index = selected;
    if (index != null && index >= 0 && index < count) {
      final centerX = axis.left + slot * (index + .5);
      canvas.drawLine(
        Offset(centerX, _Axis.top),
        Offset(centerX, base),
        Paint()..color = style.tones.textPrimary.withValues(alpha: .28),
      );
      _readout(canvas, Offset(axis.left, 0), style, [
        formatters.date(widget.points[index].date),
        formatters.value(widget.points[index].value),
      ]);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter oldDelegate) =>
      oldDelegate.widget.points != widget.points ||
      oldDelegate.widget.color != widget.color ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected;
}

// ---------------------------------------------------------------------------
// 体能 / 疲劳 / 状况
// ---------------------------------------------------------------------------

/// 训练状态的主图：体能和疲劳两条曲线，中间夹出的带子就是状况。
///
/// 体能高于疲劳时带子是强调色（可以练），反过来是警示色的淡阶（该歇了）。
class FormChart extends StatefulWidget {
  const FormChart({
    required this.points,
    required this.fitnessLabel,
    required this.fatigueLabel,
    required this.formLabel,
    this.height = 240,
    this.valueFormatter,
    this.axisLabelFormatter,
    super.key,
  });

  final List<FormPoint> points;
  final String fitnessLabel;
  final String fatigueLabel;
  final String formLabel;
  final double height;
  final String Function(double value)? valueFormatter;
  final String Function(DateTime date)? axisLabelFormatter;

  @override
  State<FormChart> createState() => _FormChartState();
}

class _FormChartState extends State<FormChart>
    with SingleTickerProviderStateMixin<FormChart>, _ChartMotion<FormChart> {
  @override
  void didUpdateWidget(covariant FormChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncAnimation(!identical(oldWidget.points, widget.points));
  }

  @override
  Widget build(BuildContext context) {
    final hasLine = widget.points.any(
      (point) => point.fitness != null || point.fatigue != null,
    );
    if (!hasLine || widget.points.length < 2) {
      return SizedBox(height: widget.height);
    }
    final style = _ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = _FormPainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
          fitnessColor: AppPalette.distance(context),
          fatigueColor: AppPalette.load(context),
        );
        return surface(
          height: widget.height,
          axis: painter.axis,
          count: widget.points.length,
          painter: (progress, selected) => painter
            ..progress = progress
            ..selected = selected,
        );
      },
    );
  }
}

class _FormPainter extends CustomPainter {
  _FormPainter({
    required this.widget,
    required this.style,
    required this.size,
    required this.fitnessColor,
    required this.fatigueColor,
  }) : formatters = _Formatters(
         widget.valueFormatter ?? _compact,
         widget.axisLabelFormatter ?? formatShortDate,
       ) {
    values = [
      for (final point in widget.points)
        ...[point.fitness, point.fatigue].nonNulls,
    ];
    yValues = values.isEmpty ? const [0, .5, 1] : _LinePainter._spread(values);
    axis = _Axis(
      size,
      left: _labelColumn(yValues.map(formatters.value), style.label),
      right: 44,
    );
  }

  final FormChart widget;
  final _ChartStyle style;
  final Size size;
  final _Formatters formatters;
  final Color fitnessColor;
  final Color fatigueColor;
  late final List<double> values;
  late final List<double> yValues;
  late final _Axis axis;

  double progress = 1;
  int? selected;

  double _y(double value) {
    final low = yValues.first;
    final high = yValues.last;
    return _Axis.top + (high - value) / (high - low) * axis.height;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = AppMotion.curve.transform(progress);
    final tones = style.tones;
    final points = widget.points;
    final count = points.length;

    _gridLines(
      canvas,
      axis,
      [yValues[2], yValues[1], yValues[0]],
      _y,
      formatters.value,
      style,
    );
    _xLabels(
      canvas,
      axis,
      [for (final point in points) point.date],
      formatters.date,
      style,
    );

    Offset at(int index, double value) =>
        Offset(_x(axis, index, count), _y(value));

    // 连续有数据的段；断开的地方不连线。
    Iterable<List<int>> runs(bool Function(FormPoint point) has) sync* {
      var run = <int>[];
      for (var index = 0; index < count; index++) {
        if (has(points[index])) {
          run.add(index);
        } else if (run.isNotEmpty) {
          yield run;
          run = <int>[];
        }
      }
      if (run.isNotEmpty) yield run;
    }

    double xOf(int index) => _x(axis, index, count);

    final base = _Axis.top + axis.height;
    Path below(Path line, int first, int last) => Path.from(line)
      ..lineTo(xOf(last), base)
      ..lineTo(xOf(first), base)
      ..close();

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(axis.left, 0, axis.width * t + 1, size.height),
    );

    // 两条线都有数据的那一段，夹出的带子才有着色。
    for (final run in runs(
      (point) => point.fitness != null && point.fatigue != null,
    )) {
      if (run.length < 2) continue;
      final fitnessPath = _curve([
        for (final index in run) at(index, points[index].fitness!),
      ], smooth: true);
      final fatiguePath = _curve([
        for (final index in run) at(index, points[index].fatigue!),
      ], smooth: true);
      final ready = Path.combine(
        PathOperation.difference,
        below(fitnessPath, run.first, run.last),
        below(fatiguePath, run.first, run.last),
      );
      final tired = Path.combine(
        PathOperation.difference,
        below(fatiguePath, run.first, run.last),
        below(fitnessPath, run.first, run.last),
      );
      canvas.drawPath(
        ready,
        Paint()..color = tones.accent.withValues(alpha: .18),
      );
      canvas.drawPath(
        tired,
        Paint()..color = tones.negative.withValues(alpha: .16),
      );
    }
    for (final run in runs((point) => point.fitness != null)) {
      if (run.length < 2) continue;
      canvas.drawPath(
        _curve([
          for (final index in run) at(index, points[index].fitness!),
        ], smooth: true),
        Paint()
          ..color = fitnessColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final run in runs((point) => point.fatigue != null)) {
      if (run.length < 2) continue;
      canvas.drawPath(
        _curve([
          for (final index in run) at(index, points[index].fatigue!),
        ], smooth: true),
        Paint()
          ..color = fatigueColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    // 末端标出今天的两个数：体能写在线的上方，疲劳写在下方，不会互相压住。
    if (t > .95) {
      final lastFitness = points.lastIndexWhere(
        (point) => point.fitness != null,
      );
      final lastFatigue = points.lastIndexWhere(
        (point) => point.fatigue != null,
      );
      if (lastFitness >= 0) {
        final end = at(lastFitness, points[lastFitness].fitness!);
        _dot(canvas, end, 3.5, fitnessColor, tones.card);
        _text(
          canvas,
          formatters.value(points[lastFitness].fitness!),
          Offset(end.dx + 8, end.dy - 18),
          style.label.copyWith(
            color: fitnessColor,
            fontWeight: FontWeight.w600,
          ),
        );
      }
      if (lastFatigue >= 0) {
        final end = at(lastFatigue, points[lastFatigue].fatigue!);
        _dot(canvas, end, 3.5, fatigueColor, tones.card);
        _text(
          canvas,
          formatters.value(points[lastFatigue].fatigue!),
          Offset(end.dx + 8, end.dy + 6),
          style.label.copyWith(
            color: fatigueColor,
            fontWeight: FontWeight.w600,
          ),
        );
      }
    }

    final index = selected;
    if (index != null && index >= 0 && index < count) {
      final point = points[index];
      canvas.drawLine(
        Offset(xOf(index), _Axis.top),
        Offset(xOf(index), base),
        Paint()..color = tones.textPrimary.withValues(alpha: .28),
      );
      final parts = <String>[formatters.date(point.date)];
      final fitness = point.fitness;
      final fatigue = point.fatigue;
      if (fitness != null) {
        parts.add('${widget.fitnessLabel} ${formatters.value(fitness)}');
      }
      if (fatigue != null) {
        parts.add('${widget.fatigueLabel} ${formatters.value(fatigue)}');
      }
      if (fitness != null && fatigue != null) {
        parts.add('${widget.formLabel} ${_signed(fitness - fatigue)}');
      }
      _readout(canvas, Offset(axis.left, 0), style, parts);
      if (fitness != null) {
        _dot(canvas, at(index, fitness), 4, fitnessColor, tones.card);
      }
      if (fatigue != null) {
        _dot(canvas, at(index, fatigue), 4, fatigueColor, tones.card);
      }
    }
  }

  String _signed(double value) {
    final text = formatters.value(value);
    return value > 0 ? '+$text' : text;
  }

  @override
  bool shouldRepaint(covariant _FormPainter oldDelegate) =>
      oldDelegate.widget.points != widget.points ||
      oldDelegate.fitnessColor != fitnessColor ||
      oldDelegate.fatigueColor != fatigueColor ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected;
}

// ---------------------------------------------------------------------------
// 刻度条和标尺
// ---------------------------------------------------------------------------

/// 一排细刻度，每个刻度是一天：实心代表这天达标。
class RecoveryTickStrip extends StatelessWidget {
  const RecoveryTickStrip({required this.days, this.height = 28, super.key});

  /// 每天是否充分恢复；没有数据的那天是 null。
  final List<bool?> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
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
    );
  }
}

class _TicksPainter extends CustomPainter {
  const _TicksPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty) return;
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

/// 配速标尺：E 到 R 六段，一根橙色游标指出现在的配速落在哪一段。
///
/// 这是这个产品的签名细节，只出现在配速区间和训练详情里。
class PaceRuler extends StatelessWidget {
  const PaceRuler({
    required this.zones,
    this.markerSec,
    this.valueFormatter = formatPace,
    super.key,
  });

  final List<PaceZoneMark> zones;

  /// 要标出的配速，秒每公里；不在任何一段里就不画游标。
  final double? markerSec;
  final String Function(double sec) valueFormatter;

  static const double _barTop = 10;
  static const double _barHeight = 24;

  @override
  Widget build(BuildContext context) {
    final style = _ChartStyle.of(context);
    return SizedBox(
      height: _barTop + _barHeight + 20,
      width: double.infinity,
      child: CustomPaint(
        painter: _RulerPainter(
          labels: [for (final zone in zones) zone.letter],
          boundaries: [
            for (final zone in zones) zone.slowSec,
            zones.last.fastSec,
          ],
          active: zones.indexWhere(
            (zone) =>
                markerSec != null &&
                markerSec! <= zone.slowSec &&
                markerSec! >= zone.fastSec,
          ),
          marker: markerSec == null || zones.isEmpty
              ? null
              : _markerPosition(zones, markerSec!),
          format: valueFormatter,
          style: style,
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
      // 超出最快一段的也算落在最后一段里。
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

/// 跑力水平量表：五段用中性色的淡阶，当前那一段上色，一根竖线指出位置。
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
    final style = _ChartStyle.of(context);
    final ratio = value == null
        ? null
        : ((value! - min) / (max - min)).clamp(0.0, 1.0);
    return SizedBox(
      height: PaceRuler._barTop + PaceRuler._barHeight + 20,
      width: double.infinity,
      child: CustomPaint(
        painter: _RulerPainter(
          labels: labels,
          boundaries: const [],
          active: ratio == null
              ? -1
              : (ratio * labels.length).floor().clamp(0, labels.length - 1),
          marker: ratio,
          format: (_) => '',
          style: style,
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
  });

  final List<String> labels;

  /// 每段右端的数值，比段数多一个；空的话段内写名字、下面不标数。
  final List<double> boundaries;
  final int active;
  final double? marker;
  final String Function(double value) format;
  final _ChartStyle style;

  static const double _top = PaceRuler._barTop;
  static const double _height = PaceRuler._barHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final tones = style.tones;
    final count = labels.length;
    if (count == 0) return;
    final hasBoundaries = boundaries.length == count + 1;
    const gap = 2.0;
    final segment = (size.width - (count - 1) * gap) / count;
    for (var index = 0; index < count; index++) {
      final rect = Rect.fromLTWH(
        index * (segment + gap),
        _top,
        segment,
        _height,
      );
      final isActive = index == active;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()
          ..color = isActive
              ? tones.accentSoft
              : tones.textPrimary.withValues(alpha: .05 + .035 * index),
      );
      _text(
        canvas,
        labels[index],
        Offset(rect.center.dx, rect.center.dy - 8),
        style.label.copyWith(
          color: isActive ? tones.accentInk : tones.textSecondary,
          fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
        ),
        align: TextAlign.center,
      );
    }
    if (hasBoundaries) {
      for (var index = 0; index <= count; index++) {
        final x = index == count
            ? size.width
            : index * (segment + gap) - gap / 2;
        _text(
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
      final x = (mark * size.width).clamp(1.0, size.width - 1);
      canvas.drawLine(
        Offset(x, _top - 6),
        Offset(x, _top + _height),
        Paint()
          ..color = tones.accent
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        Path()
          ..moveTo(x - 4, _top - 6)
          ..lineTo(x + 4, _top - 6)
          ..lineTo(x, _top)
          ..close(),
        Paint()..color = tones.accent,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) =>
      oldDelegate.labels != labels ||
      oldDelegate.boundaries != boundaries ||
      oldDelegate.active != active ||
      oldDelegate.marker != marker;
}

// ---------------------------------------------------------------------------
// 小工具
// ---------------------------------------------------------------------------

class _Formatters {
  const _Formatters(this.value, this.date);

  final String Function(double value) value;
  final String Function(DateTime date) date;
}

String _compact(double value) {
  if (!value.isFinite) return '--';
  if (value.abs() >= 100) return value.round().toString();
  return value.toStringAsFixed(1);
}
