import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Draws a photo, filling its box. Small places show the thumb; [full] shows
/// the whole picture, over the thumb until it's there. Photos in the sample
/// journal are painted.
class PhotoImage extends StatelessWidget {
  const PhotoImage(this.photo, {super.key, this.full = false});

  final Photo photo;
  final bool full;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: photo.caption ?? 'Photo',
      child: RepaintBoundary(
        child: switch (photo.seed) {
          final seed? => CustomPaint(
            painter: _Landscape(seed),
            size: Size.infinite,
            isComplex: true,
          ),
          null => _picture(context),
        },
      ),
    );
  }

  Widget _picture(BuildContext context) {
    // Read without listening: a photo never changes.
    final store = context
        .getInheritedWidgetOfExactType<JournalScope>()!
        .notifier!;
    final blank = ColoredBox(
      color: context.colors.tag,
      child: const SizedBox.expand(),
    );
    Widget draw({required bool thumb, required Widget waiting}) => Image(
      image: _StoredPhoto(store, photo.id, thumb: thumb),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (_, image, frame, atOnce) =>
          frame == null && !atOnce ? waiting : image,
      errorBuilder: (context, _, _) => thumb == full
          ? waiting
          : ColoredBox(
              color: context.colors.tag,
              child: Center(
                child: DriftIcon(
                  DriftIcons.photo,
                  size: 20,
                  color: context.colors.faint,
                ),
              ),
            ),
    );
    final small = draw(thumb: true, waiting: blank);
    return full ? draw(thumb: false, waiting: small) : small;
  }
}

/// A photo from the phone's own files, or from the server the first time.
class _StoredPhoto extends ImageProvider<_StoredPhoto> {
  const _StoredPhoto(this.store, this.id, {required this.thumb});

  final JournalStore store;
  final String id;
  final bool thumb;

  @override
  Future<_StoredPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _StoredPhoto key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await store.photoBytes(id, thumb: thumb);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } on Object {
      // Forget the failure, so the next time it's shown it's tried again.
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _StoredPhoto &&
      other.store == store &&
      other.id == id &&
      other.thumb == thumb;

  @override
  int get hashCode => Object.hash(store, id, thumb);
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
