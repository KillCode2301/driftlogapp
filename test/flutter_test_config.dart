import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts, so text takes the room it takes on a phone.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader(
    'Inter',
  )..addFont(rootBundle.load('assets/fonts/Inter.ttf'))).load();
  await (FontLoader('Literata')
        ..addFont(rootBundle.load('assets/fonts/Literata.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Literata-Italic.ttf')))
      .load();
  await testMain();
}
