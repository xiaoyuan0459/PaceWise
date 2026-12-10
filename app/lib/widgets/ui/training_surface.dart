import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/appearance.dart';
import 'package:pacebridge/app/theme.dart';

final _trainingTheme = buildDarkTheme();

/// 深底训练摘要。跑道线仅作背景，数据与操作由正文提供。
class TrainingSurface extends StatelessWidget {
  const TrainingSurface({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final theme = SystemAccentScope.darkThemeOf(context) ?? _trainingTheme;
    final tones = theme.extension<AppTones>()!;
    return Theme(
      data: theme,
      child: Material(
        color: tones.card,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.panelRadius,
          side: BorderSide(color: tones.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _TrackLines(tones.accent)),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(AppSpace.cardOf(context)),
              child: Builder(builder: builder),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackLines extends CustomPainter {
  const _TrackLines(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    const lane = 12.0;
    final outer = Rect.fromLTWH(
      0,
      -size.height * .56,
      math.max(width * .56, 144),
      size.height * 1.28,
    );
    final track = RRect.fromRectAndRadius(outer, const Radius.circular(72));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(width * .48, 0, width * .52, size.height))
      ..translate(width * .63, size.height * .30)
      ..rotate(-math.pi / 6);
    for (var i = 0; i < 5; i++) {
      line.color = color.withValues(alpha: .24 - i * .035);
      canvas.drawRRect(track.inflate(i * lane), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TrackLines oldDelegate) =>
      oldDelegate.color != color;
}
