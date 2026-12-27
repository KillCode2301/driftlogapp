import 'package:driftlogapp/app/app.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/features/auth/presentation/sign_in_page.dart';
import 'package:driftlogapp/features/timeline/presentation/timeline_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  testWidgets('asks for sign-in first, then opens the timeline', (
    tester,
  ) async {
    await openApp(tester, signedIn: false);
    expect(find.byType(SignInPage), findsOneWidget);

    await tester.enterText(find.byKey(const Key('email')), 'me@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'short');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Your password has at least 8 characters.'), findsOne);

    await tester.enterText(find.byKey(const Key('password')), 'long enough');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(TimelinePage), findsOneWidget);
  });

  testWidgets('signing out leads back to sign-in', (tester) async {
    await openApp(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('tells about problems, even ones from before the first screen', (
    tester,
  ) async {
    final store = JournalStore(clock: () => testNow)
      ..report('Your session ended.');
    addTearDown(store.dispose);
    await tester.pumpWidget(DriftlogApp(store: store));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Your session ended.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Your session ended.'), findsNothing);

    store.report('No, thanks');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No, thanks'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  // Any overflow or build error on a screen fails its test.
  final screens = [
    Routes.home,
    Routes.tagged('Running'),
    Routes.search,
    Routes.calendar,
    Routes.photos,
    Routes.analytics,
    Routes.people,
    Routes.person('maya'),
    Routes.person('leo'),
    Routes.constellation,
    Routes.storylines,
    Routes.storyline('moving'),
    Routes.connections,
    Routes.tags,
    Routes.trash,
    Routes.settings,
    Routes.entry('harbour'),
    Routes.entry('enough'),
    Routes.entry('letter-0'),
    Routes.entry('untitled'),
    Routes.entry('missing'),
    Routes.editEntry('harbour'),
    Routes.history('harbour'),
    Routes.newEntry(DateTime(2026, 12, 3)),
  ];
  const setups = [
    (name: 'light phone', size: phone, theme: ThemeMode.light, scale: 1.0),
    (
      name: 'small dark phone, large text',
      size: Size(360, 640),
      theme: ThemeMode.dark,
      scale: 1.6,
    ),
    (
      name: 'unfolded',
      size: Size(852, 883),
      theme: ThemeMode.light,
      scale: 1.0,
    ),
  ];
  for (final s in setups) {
    group(s.name, () {
      for (final location in screens) {
        testWidgets('$location fits', (tester) async {
          await openApp(
            tester,
            location: location,
            size: s.size,
            theme: s.theme,
            textScale: s.scale,
          );
          expect(tester.takeException(), isNull);
          final scrollable = find.byType(Scrollable);
          if (scrollable.evaluate().isEmpty) return;
          await tester.drag(
            scrollable.last,
            const Offset(0, -1500),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
