import 'dart:typed_data';

import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  const offset = Duration(hours: 5);

  testWidgets('shrinks, turns upright and drops the camera’s details', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final original = img.Image(width: 3000, height: 1500)
        ..clear(img.ColorRgb8(200, 80, 40));
      original.exif.imageIfd.orientation = 6;
      original.exif.exifIfd['DateTimeOriginal'] = img.IfdValueAscii(
        '2026:12:20 07:15:00',
      );
      final photo = await preparePhoto(img.encodeJpg(original), offset: offset);

      expect((photo.width, photo.height), (1024, 2048));
      expect(photo.takenAt, DateTime.utc(2026, 12, 20, 2, 15));
      expect(photo.hash, hasLength(64));
      final thumb = img.decodeJpg(photo.thumb)!;
      expect((thumb.width, thumb.height), (200, 400));
      expect(img.decodeJpg(photo.display)!.exif.isEmpty, isTrue);
    });
  });

  testWidgets('puts see-through pictures on white and keeps small ones small', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final clear = img.Image(width: 20, height: 10, numChannels: 4);
      final photo = await preparePhoto(img.encodePng(clear), offset: offset);
      expect((photo.width, photo.height), (20, 10));
      expect(photo.takenAt, isNull);
      final p = img.decodeJpg(photo.display)!.getPixel(5, 5);
      expect([p.r, p.g, p.b], everyElement(greaterThan(250)));
    });
  });

  testWidgets('refuses what isn’t a picture', (tester) async {
    await tester.runAsync(() async {
      await expectLater(
        preparePhoto(Uint8List.fromList([1, 2, 3]), offset: offset),
        throwsA(anything),
      );
    });
  });
}
