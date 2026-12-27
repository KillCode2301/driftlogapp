import 'dart:async';

import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/entry_rows.dart';
import 'package:driftlogapp/features/entries/presentation/entry_page.dart';
import 'package:driftlogapp/features/entries/presentation/envelope_opening.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  testWidgets('writes a new entry with a tag and formatting', (tester) async {
    final store = await openApp(tester);
    final before = store.entries.length;

    await tester.tap(find.text('Jot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write an entry yourself'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('title')), 'A small win');
    await tester.enterText(find.byKey(const Key('body')), 'It worked');
    await tester.tap(find.bySemanticsLabel('Bulleted list'));
    await tester.pump();
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('tag')), 'Wins');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(EntryPage), findsOneWidget);
    expect(store.entries, hasLength(before + 1));
    final entry = store.entries.firstWhere((e) => e.title == 'A small win');
    expect(entry.body, '- It worked');
    expect(entry.tags, ['Wins']);
    expect(store.tags.map((t) => t.name), contains('Wins'));

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Driftlog'), findsOneWidget);
    expect(find.text('A small win'), findsOneWidget);
  });

  testWidgets('tag and link fields take the focus from the text', (
    tester,
  ) async {
    await openApp(tester, location: Routes.newEntry());
    final body = find.byKey(const Key('body'));
    await tester.enterText(body, 'A line\n\n' * 60);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is IconAction && w.label == 'Add tag'),
    );
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('Wins');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Wins').hitTestable(), findsOneWidget);

    await tester.showKeyboard(body);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Link'));
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('example.com');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(body).controller!.text,
      contains('](https://example.com)'),
    );
  });

  testWidgets('asks before throwing away a changed entry', (tester) async {
    final store = await openApp(tester, location: Routes.entry('harbour'));
    final title = store.entry('harbour')!.title;
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('title')), 'Changed');

    // The system back button asks, just as Cancel does.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Undo the changes you made just now?'), findsOneWidget);
    await tester.tap(find.text('Undo changes'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryPage), findsOneWidget);
    expect(store.entry('harbour')!.title, title);
  });

  testWidgets('deletes an entry, then restores it from the Trash', (
    tester,
  ) async {
    final store = await openApp(tester);
    final title = store.entry('rain')!.title!;
    await tester.scrollUntilVisible(find.text(title), 200);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to Trash'));
    await tester.pumpAndSettle();
    expect(store.entry('rain'), isNull);
    expect(find.text(title), findsNothing);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trash'));
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    await tester.tap(find.text('Restore').first);
    await tester.pumpAndSettle();
    expect(store.entry('rain'), isNotNull);
  });

  testWidgets('changes a mood from the entry page', (tester) async {
    final store = await openApp(tester, location: Routes.entry('harbour'));
    await tester.tap(find.text(store.entry('harbour')!.mood!.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tired'));
    await tester.pumpAndSettle();
    expect(store.entry('harbour')!.mood, Mood.tired);
    expect(find.text('Tired'), findsOneWidget);
  });

  testWidgets('finds entries by word and by date', (tester) async {
    await openApp(tester, location: Routes.search);
    expect(find.text('Search your journal'), findsOneWidget);

    Future<void> search(String q) async {
      await tester.enterText(find.byKey(const Key('search')), q);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    await search('harbour');
    expect(find.textContaining(RegExp(r'^\d+ entr')), findsOneWidget);
    await search('zzzz');
    expect(find.text('Nothing matches'), findsOneWidget);
    await search('December 2026');
    expect(find.text('Search the words instead'), findsOneWidget);
    expect(find.text('Nothing matches'), findsNothing);
  });

  testWidgets('makes a share link and switches it off', (tester) async {
    final store = await openApp(tester, location: Routes.entry('rain'));
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Make link'));
    await tester.tap(find.text('Make link'));
    await tester.pumpAndSettle();
    expect(store.entry('rain')!.shares.single.on, isTrue);

    final onOff = find.bySemanticsLabel('This link works');
    await tester.ensureVisible(onOff);
    await tester.tap(onOff);
    await tester.pumpAndSettle();
    expect(store.entry('rain')!.shares.single.on, isFalse);
  });

  testWidgets('saves a jot and closes the sheet', (tester) async {
    final store = await openApp(tester);
    final before = store.jots.length;
    await tester.tap(find.text('Jot'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('jot')), 'Bought lemons');
    await tester.pump();
    await tester.tap(find.text('Save note'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(store.jots, hasLength(before + 1));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
    expect(find.text('Jot for today'), findsNothing);
  });

  testWidgets('renames a tag and makes it a person', (tester) async {
    final store = await openApp(tester, location: Routes.tags);
    final first = store.tags.firstWhere((t) => !t.person);
    final row = find.ancestor(
      of: find.text(first.name),
      matching: find.byKey(ValueKey(first.id)),
    );
    await tester.scrollUntilVisible(row, 200);
    await tester.tap(find.descendant(of: row, matching: find.text('Person')));
    await tester.pumpAndSettle();
    expect(store.tag(first.id)!.person, isTrue);
    await tester.tap(find.descendant(of: row, matching: find.text('Rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(ValueKey(first.id)),
        matching: find.byType(TextField),
      ),
      'Zebra',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.tag(first.id)!.name, 'Zebra');
  });

  testWidgets('shows a new token once, above the form', (tester) async {
    final store = await openApp(tester, location: '/connections');
    await tester.ensureVisible(find.text('New token'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Token name, like Shortcuts'),
      'Backup',
    );
    await tester.tap(find.text('New token'));
    await tester.pumpAndSettle();
    expect(store.tokens.last.name, 'Backup');
    expect(
      find.text('dl_sample_token_that_opens_nothing', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('opens a day from the calendar', (tester) async {
    await openApp(tester, location: Routes.calendar);
    await tester.tap(find.bySemanticsLabel(RegExp('^Thursday, 31 December')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing written this day'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Previous month'));
    await tester.pumpAndSettle();
    expect(find.textContaining('November'), findsWidgets);
  });

  testWidgets('switches the theme in Settings', (tester) async {
    final store = await openApp(tester, location: Routes.settings);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(store.themeMode, ThemeMode.dark);
    final context = tester.element(find.text('Settings'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('month headers follow a theme changed on another screen', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    final bar = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(BackdropFilter).first,
            matching: find.byType(Container),
          )
          .first,
    );
    expect(bar.color!.computeLuminance(), lessThan(0.1));
  });

  testWidgets('entry animations play through to the finished page', (
    tester,
  ) async {
    for (final id in ['harbour', 'letter-0', 'enough']) {
      await openApp(tester, location: Routes.entry(id), reduceMotion: false);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the envelope shows a plain, undecorated letter', (tester) async {
    await openApp(tester, reduceMotion: false);
    final context = tester.element(find.text('Driftlog'));
    unawaited(GoRouter.of(context).push(Routes.entry('letter-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    final text = tester.widget<RichText>(
      find.descendant(
        of: find.byType(EnvelopeOpening),
        matching: find.byType(RichText),
      ),
    );
    expect(text.text.style!.decoration, isNot(TextDecoration.underline));
    await tester.pumpAndSettle();
  });

  testWidgets('older entries load on request', (tester) async {
    await openApp(tester);
    await tester.scrollUntilVisible(
      find.text('Older entries'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Older entries'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
