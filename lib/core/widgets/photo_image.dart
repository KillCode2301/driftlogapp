import 'dart:math' as math;

import 'package:driftlogapp/core/journal/models.dart';
import 'package:material_ui/material_ui.dart';

/// Draws a photo. Until real photos load from the backend, each one is a small
/// painted landscape picked by its seed.
class PhotoImage extends StatelessWidget {
  const PhotoImage(this.photo, {super.key});

  final Photo photo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: photo.caption ?? 'Photo',
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _Landscape(photo.seed),
          size: Size.infinite,
          isComplex: true,
        ),
      ),
    );
  }
}

class _Landscape extends CustomPainter {
  const _Landscape(this.seed);

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed * 7919);
    final hue = random.nextDouble() * 360;
    final dusk = random.nextBool();
    final box = Offset.zero & size;
    Color tone(double shift, double s, double l) =>
        HSLColor.fromAHSL(1, (hue + shift) % 360, s, l).toColor();

    canvas
      ..save()
      ..clipRect(box)
      ..drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dusk
                ? [tone(0, 0.35, 0.34), tone(40, 0.55, 0.72)]
                : [tone(0, 0.4, 0.72), tone(30, 0.45, 0.9)],
          ).createShader(box),
      );

    final sun = Offset(
      size.width * (0.2 + random.nextDouble() * 0.6),
      size.height * (0.24 + random.nextDouble() * 0.2),
    );
    canvas.drawCircle(
      sun,
      size.shortestSide * 0.1,
      Paint()..color = tone(50, 0.7, 0.93).withValues(alpha: 0.9),
    );

    for (var layer = 0; layer < 4; layer++) {
      final base = size.height * (0.5 + layer * 0.13);
      final swell = size.height * (0.08 - layer * 0.012);
      final phase = random.nextDouble() * math.pi * 2;
      final waves = 1 + random.nextDouble() * 1.6;
      final path = Path()..moveTo(0, size.height);
      for (var i = 0; i <= 40; i++) {
        final u = i / 40;
        path.lineTo(
          u * size.width,
          base +
              math.sin(u * math.pi * 2 * waves + phase) * swell +
              math.sin(u * math.pi * 5 * waves + phase * 2) * swell * 0.25,
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = tone(
            layer * 8.0,
            0.3,
            (dusk ? 0.42 : 0.6) - layer * (dusk ? 0.09 : 0.11),
          ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Landscape old) => old.seed != seed;
}
