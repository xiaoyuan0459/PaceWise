import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';

/// 品牌标记：两道向上的箭头，一笔橙色，没有渐变和光晕。
///
/// 读作「配速一路向上」。用在侧栏和关于页。
class AppMark extends StatelessWidget {
  const AppMark({this.size = 20, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(color ?? AppTones.of(context).accent),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 20;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void stroke(List<(double, double)> points) {
      final path = Path()
        ..moveTo(points.first.$1 * unit, points.first.$2 * unit);
      for (final (x, y) in points.skip(1)) {
        path.lineTo(x * unit, y * unit);
      }
      canvas.drawPath(path, paint);
    }

    stroke(const [(4, 12), (10, 6), (16, 12)]);
    stroke(const [(6, 17), (10, 13), (14, 17)]);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
