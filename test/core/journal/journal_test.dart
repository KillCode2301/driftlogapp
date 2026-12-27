import 'dart:convert';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/date_query.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_data.dart';
import 'package:driftlogapp/core/journal/journal_stats.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 27);

  group('parseSearchQuery', () {
    DateMatch? date(String q) => parseSearchQuery(q, today).date;

    test('reads days, months, years and relative days', () {
      expect(date('27 Aug 2025')!.contains(DateTime(2025, 8, 27)), isTrue);
      expect(date('27 Aug 2025')!.contains(DateTime(2025, 8, 26)), isFalse);
      expect(date('Aug 2025')!.contains(DateTime(2025, 8, 31)), isTrue);
      expect(date('yesterday')!.contains(DateTime(2026, 12, 26)), isTrue);
    });

    test('a day without a year means every year', () {
      final d = date('27 Aug')!;
      expect(d.contains(DateTime(2024, 8, 27)), isTrue);
      expect(d.contains(DateTime(2025, 8, 27)), isTrue);
    });

    test('leaves words and quoted text alone', () {
      expect(parseSearchQuery('long walk', today), (
        words: 'long walk',
        date: null,
      ));
      expect(date('"27 Aug"'), isNull);
    });
  });

  group('streaksOf', () {
    List<DateTime> ago(List<int> days) => [
      for (final n in days) addDays(today, -n),
    ];

    test('counts back from today, or from yesterday', () {
      expect(streaksOf(ago([0, 1, 2]), today).current, 3);
      expect(streaksOf(ago([1, 2]), today).current, 2);
      expect(streaksOf(ago([2, 3]), today).current, 0);
      expect(streaksOf(const [], today), (
        current: 0,
        longest: 0,
        longestEnd: null,
      ));
    });

    test('finds the longest run and when it ended', () {
      final s = streaksOf(ago([0, 10, 11, 12, 13]), today);
      expect((s.current, s.longest), (1, 4));
      expect(s.longestEnd, addDays(today, -10));
    });
  });

  group('entry text', () {
    test('plainText drops the Markdown', () {
      expect(
        plainText(
          '## Hi\n\n- **one**\n- [two](https://x.co)\n![a](/api/photos/1)',
        ),
        'Hi one two',
      );
      expect(wordCount(''), 0);
      expect(wordCount('two *words*'), 2);
    });

    test('splitSignOff finds the closing lines', () {
      expect(
        splitSignOff('Dear you,\n\nHello.\n\nYours,\nMe').signOff,
        'Yours,\nMe',
      );
      expect(splitSignOff('Only one paragraph').signOff, '');
    });

    test('inline photos are found and removed', () {
      const body = 'One\n\n![Sea](/api/photos/p1)\n\nTwo';
      expect(inlinePhotoIds(body), {'p1'});
      expect(removeInlinePhoto(body, 'p1'), 'One\n\nTwo');
    });

    test('blank lines from the web editor read and save as they were', () {
      const stored = 'One\n\n<br />\n\n<br />\n\nTwo\n\nThree';
      expect(editableText(stored), 'One\n\n\n\nTwo\n\nThree');
      expect(storedText(editableText(stored)), stored);
      expect(plainText(stored), isNot(contains('<')));
    });

    test('tags are cleaned and compared without case', () {
      expect(uniqueTags(['#Home ', 'home', '', 'Work']), ['Home', 'Work']);
      expect(isDeep(['deep reflection']), isTrue);
      expect(isDeep(['Deep Reflection', 'My Someone']), isFalse);
    });
  });

  group('JournalStore', () {
    late JournalStore store;
    setUp(() {
      store = JournalStore(clock: () => DateTime(2026, 12, 27, 18, 30));
    });
    tearDown(() => store.dispose());

    test('starts with entries of every kind, none in the future', () {
      final entries = store.entries;
      expect(entries.any((e) => e.letter), isTrue);
      expect(entries.any((e) => e.deep), isTrue);
      expect(entries.any((e) => e.at.isAfter(store.now)), isFalse);
      expect({for (final e in entries) e.id}, hasLength(entries.length));
      expect(store.onThisDay, isNotEmpty);
      for (final s in store.storylines) {
        expect(store.entriesIn(s), hasLength(s.entryIds.length));
      }
    });

    test('the sample works at any hour, and just after midnight', () {
      for (final now in [
        DateTime(2027, 1, 1, 0, 1),
        DateTime(2028, 2, 29, 12),
      ]) {
        final s = JournalStore(clock: () => now);
        expect(s.entries.where((e) => e.at.isAfter(now)), isEmpty);
        expect(s.jots.where((j) => j.at.isAfter(now)), isEmpty);
        s.dispose();
      }
    });

    test(
      'saving keeps the version before, and restoring brings it back',
      () async {
        final e = store.entry('rain')!;
        store.saveEntry(e.copyWith(body: 'New'));
        final saved = store.entry('rain')!;
        expect(saved.revisions.first.body, e.body);
        await store.restoreRevision('rain', saved.revisions.first.id);
        expect(store.entry('rain')!.body, e.body);
      },
    );

    test('a journal reads back from its own JSON the same', () {
      final json = store.data.toJson();
      final again = JournalData.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, Object?>,
        origin: 'https://driftlog.example',
      );
      expect(again.toJson(), json);
      expect(again.entries, hasLength(store.data.entries.length));
    });

    test('renaming a tag to a taken name merges the two', () {
      final [a, b] = store.tags.where((t) => !t.person).take(2).toList();
      final both = {
        for (final e in [...store.tagged(a.name), ...store.tagged(b.name)])
          e.id,
      };
      store.renameTag(a.id, b.name.toUpperCase());
      expect(store.tag(a.id), isNull);
      expect(store.tagged(b.name), hasLength(both.length));
    });

    test('the Trash switches share links off', () {
      expect(store.entry('harbour')!.shares.any((s) => s.on), isTrue);
      store.moveToTrash('harbour');
      expect(store.entry('harbour'), isNull);
      store.restoreEntry('harbour');
      expect(store.entry('harbour')!.shares.any((s) => s.on), isFalse);
    });
  });
}
