import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:exif/exif.dart';
import 'package:image/image.dart' as img;

/// A picture made ready to upload: a display copy and a thumb, both redrawn
/// from the pixels, so no location or other details from the camera are left.
class PreparedPhoto {
  const PreparedPhoto({
    required this.hash,
    required this.width,
    required this.height,
    required this.display,
    required this.thumb,
    this.takenAt,
  });

  /// SHA-256 of the original file, so the same picture is stored once.
  final String hash;
  final int width;
  final int height;
  final Uint8List display;
  final Uint8List thumb;
  final DateTime? takenAt;
}

const _displayEdge = 2048;
const _thumbEdge = 400;

/// The server refuses anything bigger.
const _maxDisplay = 1000000;
const _maxThumb = 200000;

/// Shrinks a picture and reads when it was taken. [offset] is the time zone
/// the camera's clock is read in. Throws when [original] isn't a picture.
Future<PreparedPhoto> preparePhoto(
  Uint8List original, {
  required Duration offset,
}) async {
  final (display, thumb) = await (
    _shrink(original, _displayEdge, _maxDisplay),
    _shrink(original, _thumbEdge, _maxThumb),
  ).wait;
  final (hash, takenAt) = await Isolate.run(
    () async => (sha256.convert(original).toString(), await _takenAt(original)),
  );
  return PreparedPhoto(
    hash: hash,
    width: display.width,
    height: display.height,
    display: display.bytes,
    thumb: thumb.bytes,
    takenAt: takenAt?.subtract(offset),
  );
}

Future<({Uint8List bytes, int width, int height})> _shrink(
  Uint8List original,
  int edge,
  int maxBytes,
) async {
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(original),
    getTargetSize: (w, h) => w <= edge && h <= edge
        ? const ui.TargetImageSize()
        : w >= h
        ? ui.TargetImageSize(width: edge)
        : ui.TargetImageSize(height: edge),
  );
  final image = (await codec.getNextFrame()).image;
  final (width, height) = (image.width, image.height);
  final pixels = (await image.toByteData())!.buffer;
  image.dispose();
  codec.dispose();
  final bytes = await Isolate.run(
    () => _jpeg(pixels.asUint8List(), width, height, maxBytes),
  );
  return (bytes: bytes, width: width, height: height);
}

Uint8List _jpeg(Uint8List rgba, int width, int height, int maxBytes) {
  // JPEG has no see-through parts. The pixels are premultiplied, so adding
  // what's missing puts them on white.
  for (var i = 0; i < rgba.length; i += 4) {
    final gap = 255 - rgba[i + 3];
    if (gap == 0) continue;
    rgba[i] += gap;
    rgba[i + 1] += gap;
    rgba[i + 2] += gap;
    rgba[i + 3] = 255;
  }
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    numChannels: 4,
  );
  for (final quality in const [84, 74, 62, 48, 34]) {
    final out = img.encodeJpg(image, quality: quality);
    if (out.length < maxBytes) return out;
  }
  throw const FormatException('The picture is too detailed to upload');
}

/// The camera's wall-clock time, as if it were UTC.
Future<DateTime?> _takenAt(Uint8List original) async {
  try {
    final tags = await readExifFromBytes(original);
    final text = '${tags['EXIF DateTimeOriginal'] ?? tags['Image DateTime']}';
    final m = RegExp(r'^(\d{4}):(\d\d):(\d\d) (\d\d):(\d\d):(\d\d)')
        .firstMatch(text);
    if (m == null) return null;
    final [y, mo, d, h, mi, s] = [
      for (var i = 1; i <= 6; i++) int.parse(m[i]!),
    ];
    return y < 1900 ? null : DateTime.utc(y, mo, d, h, mi, s);
  } on Object {
    // Plenty of pictures carry no details, or broken ones.
    return null;
  }
}
