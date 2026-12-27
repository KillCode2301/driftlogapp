import 'dart:math' as math;

import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/special_marks.dart';
import 'package:material_ui/material_ui.dart';

/// The opening on a letter's page: the seal breaks, the flap lifts, and the
/// letter slides out and grows into the page. It never takes a tap, and is
/// left out when the device asks for less motion.
class EnvelopeOpening extends StatefulWidget {
  const EnvelopeOpening({super.key});

  /// When the letter's own text starts to come in.
  static const lettersAt = Duration(milliseconds: 1700);

  @override
  State<EnvelopeOpening> createState() => _EnvelopeOpeningState();
}

class _EnvelopeOpeningState extends State<EnvelopeOpening>
    with SingleTickerProviderStateMixin {
  static const _total = 2070;
  static const _size = Size(300, 190);
  late final _at = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _at.value = 1;
    } else if (!_at.isAnimating && !_at.isCompleted) {
      _at.forward();
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  /// Progress of a part that starts at [from] and lasts [length], in ms.
  double _part(int from, int length, Curve curve) =>
      curve.transform(((_at.value * _total - from) / length).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _at,
      builder: (context, _) {
        if (_at.isCompleted) return const SizedBox.shrink();
        final c = context.colors;
        final fade = _part(1750, 320, Curves.ease);
        final out = _part(1350, 420, Curves.ease);
        final flap = _part(520, 540, const Cubic(0.5, 0, 0.2, 1));
        final paper = _part(1000, 900, const Cubic(0.3, 0.7, 0.2, 1));
        final flapped = flap > 0.55;
        return IgnorePointer(
          child: ExcludeSemantics(
            child: Opacity(
              opacity: 1 - fade,
              // Material, as this sits outside the page's Scaffold and its text
              // would have no style to start from.
              child: Material(
                color: c.paper,
                child: Center(
                  child: Opacity(
                    opacity: 1 - out,
                    child: Transform.translate(
                      offset: Offset(0, 80 * out),
                      child: SizedBox.fromSize(
                        size: _size,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: c.letterCard,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: c.letterLine),
                                ),
                              ),
                            ),
                            if (flapped) _flap(flap),
                            _paper(context, paper),
                            if (!flapped) _flap(flap),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PocketPainter(
                                  c.letterPocket,
                                  c.letterLine,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _flap(double u) {
    final c = context.colors;
    final broken = _part(260, 360, Curves.ease);
    final sealScale = broken < 0.5
        ? 1 + 0.36 * broken
        : 1.18 - (broken - 0.5) * 1.96;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 118,
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 1 / 900)
          ..rotateX(u * math.pi),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _FlapFacePainter(c.letterFlap)),
            ),
            Positioned(
              top: 100,
              left: _size.width / 2 - 17,
              child: Opacity(
                opacity: broken < 0.5 ? 1 : 2 - broken * 2,
                child: Transform.scale(
                  scale: sealScale,
                  child: const Seal(size: 34),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paper(BuildContext context, double u) {
    final c = context.colors;
    final (rise, scale, opacity) = u < 0.5
        ? (-300 * u, 1.0, 1.0)
        : (-150 - 40 * (u - 0.5), 1 + 0.6 * (u - 0.5), 2 - 2 * u);
    return Positioned(
      top: 12,
      left: 14,
      right: 14,
      height: 168,
      child: Opacity(
        opacity: opacity.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, rise),
          child: Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: c.paper,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'My Someone,',
                    textScaler: TextScaler.noScaling,
                    style: context.serif(13, italic: true),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < 6; i++)
                    Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 14),
                      color: c.line,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlapFacePainter extends CustomPainter {
  const _FlapFacePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_FlapFacePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The front of the envelope, with a V cut out of its top.
class _PocketPainter extends CustomPainter {
  const _PocketPainter(this.fill, this.line);

  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Path()
      ..moveTo(0, size.height * 0.38)
      ..lineTo(size.width / 2, size.height * 0.72)
      ..lineTo(size.width, size.height * 0.38);
    final front = Path.from(edge)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      )
      ..drawPath(front, Paint()..color = fill)
      ..drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = line,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PocketPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.line != line;
}
