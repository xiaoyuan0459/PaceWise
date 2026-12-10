import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/widgets/charts/chart_common.dart';

/// 训练状态的主图：体能和疲劳两条曲线，中间夹出的带子就是状况。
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
    with SingleTickerProviderStateMixin<FormChart>, ChartMotion<FormChart> {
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
    final style = ChartStyle.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _FormPainter painter() => _FormPainter(
          widget: widget,
          style: style,
          size: Size(constraints.maxWidth, widget.height),
          fitnessColor: AppPalette.distance(context),
          fatigueColor: AppPalette.load(context),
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
            final format = widget.valueFormatter ?? chartCompactValue;
            return [
              date,
              if (point.fitness case final fitness?)
                '${widget.fitnessLabel} ${format(fitness)}',
              if (point.fatigue case final fatigue?)
                '${widget.fatigueLabel} ${format(fatigue)}',
              if (point.fitness != null && point.fatigue != null)
                '${widget.formLabel} ${format(point.fitness! - point.fatigue!)}',
            ].join(' · ');
          },
          painter: (progress, selected) => painter()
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
  }) : formatters = ChartFormatters(
         widget.valueFormatter ?? chartCompactValue,
         widget.axisLabelFormatter ?? formatShortDate,
       ) {
    values = [
      for (final point in widget.points)
        ...[point.fitness, point.fatigue].nonNulls,
    ];
    yValues = values.isEmpty ? const [0, .5, 1] : spreadChartRange(values);
    axis = ChartAxis(
      size,
      left: labelColumnWidth(yValues.map(formatters.value), style.label),
      right: 44,
    );
  }

  final FormChart widget;
  final ChartStyle style;
  final Size size;
  final ChartFormatters formatters;
  final Color fitnessColor;
  final Color fatigueColor;
  late final List<double> values;
  late final List<double> yValues;
  late final ChartAxis axis;

  double progress = 1;
  int? selected;

  double _y(double value) {
    final low = yValues.first;
    final high = yValues.last;
    return ChartAxis.top + (high - value) / (high - low) * axis.height;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = AppMotion.curve.transform(progress);
    final points = widget.points;
    final count = points.length;
    final tones = style.tones;

    paintChartGridLines(
      canvas,
      axis,
      [yValues.last, yValues[1], yValues.first],
      _y,
      formatters.value,
      style,
    );
    paintChartXLabels(
      canvas,
      axis,
      [for (final point in points) point.date],
      formatters.date,
      style,
    );

    Offset at(int index, double value) =>
        Offset(chartX(axis, index, count), _y(value));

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

    double xOf(int index) => chartX(axis, index, count);

    final base = ChartAxis.top + axis.height;
    Path below(Path line, int first, int last) => Path.from(line)
      ..lineTo(xOf(last), base)
      ..lineTo(xOf(first), base)
      ..close();

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(axis.left, 0, axis.width * t + 1, size.height),
    );

    for (final run in runs(
      (point) => point.fitness != null && point.fatigue != null,
    )) {
      if (run.length < 2) continue;
      final fitnessPath = buildChartCurve([
        for (final index in run) at(index, points[index].fitness!),
      ], smooth: true);
      final fatiguePath = buildChartCurve([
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
        buildChartCurve([
          for (final index in run) at(index, points[index].fitness!),
        ], smooth: true),
        Paint()
          ..color = fitnessColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final run in runs((point) => point.fatigue != null)) {
      if (run.length < 2) continue;
      canvas.drawPath(
        buildChartCurve([
          for (final index in run) at(index, points[index].fatigue!),
        ], smooth: true),
        Paint()
          ..color = fatigueColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    if (t > .95) {
      final lastFitness = points.lastIndexWhere(
        (point) => point.fitness != null,
      );
      final lastFatigue = points.lastIndexWhere(
        (point) => point.fatigue != null,
      );
      if (lastFitness >= 0) {
        final end = at(lastFitness, points[lastFitness].fitness!);
        paintChartDot(canvas, end, 3.8, fitnessColor, tones.card);
        paintChartTag(
          canvas,
          formatters.value(points[lastFitness].fitness!),
          Offset(end.dx + 6, end.dy - 20),
          size.width,
          fitnessColor,
          style.label,
          tones,
        );
      }
      if (lastFatigue >= 0) {
        final end = at(lastFatigue, points[lastFatigue].fatigue!);
        paintChartDot(canvas, end, 3.8, fatigueColor, tones.card);
        paintChartTag(
          canvas,
          formatters.value(points[lastFatigue].fatigue!),
          Offset(end.dx + 6, end.dy + 4),
          size.width,
          fatigueColor,
          style.label,
          tones,
        );
      }
    }

    final index = selected;
    if (index != null && index >= 0 && index < count) {
      final point = points[index];
      canvas.drawLine(
        Offset(xOf(index), ChartAxis.top),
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
      paintChartReadout(
        canvas,
        Offset(axis.left, 0),
        style,
        parts,
        accent: fitnessColor,
      );
      if (fitness != null) {
        paintChartDot(canvas, at(index, fitness), 4, fitnessColor, tones.card);
      }
      if (fatigue != null) {
        paintChartDot(canvas, at(index, fatigue), 4, fatigueColor, tones.card);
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
