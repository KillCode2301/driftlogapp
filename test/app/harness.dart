import 'package:driftlogapp/app/app.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The day every widget test happens on.
final testNow = DateTime(2026, 12, 27, 18, 30);

const phone = Size(411, 914);

/// Opens the app at [location] with a fresh sample journal.
Future<JournalStore> openApp(
  WidgetTester tester, {
  String location = '/',
  Size size = phone,
  bool signedIn = true,
  ThemeMode theme = ThemeMode.light,
  double textScale = 1,
  bool reduceMotion = true,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: reduceMotion,
    );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final store = JournalStore(clock: () => testNow)
    ..signedIn = signedIn
    ..themeMode = theme;
  addTearDown(store.dispose);
  await tester.pumpWidget(DriftlogApp(store: store, initialLocation: location));
  await tester.pumpAndSettle();
  return store;
}
