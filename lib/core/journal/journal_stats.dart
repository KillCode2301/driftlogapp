import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/models.dart';

typedef Streaks = ({int current, int longest, DateTime? longestEnd});
typedef YearStat = ({int year, int entries, int words});

/// Days in a row: up to today (or yesterday, when today has no entry yet),
/// and the longest run there has been.
Streaks streaksOf(Iterable<DateTime> days, DateTime today) {
  final offsets = {for (final d in days) daysBetween(today, d)};
  final sorted = offsets.toList()..sort();
  var longest = 0;
  var run = 0;
  int? longestEnd;
  for (var i = 0; i < sorted.length; i++) {
    run = i > 0 && sorted[i] == sorted[i - 1] + 1 ? run + 1 : 1;
    if (run >= longest) {
      longest = run;
      longestEnd = sorted[i];
    }
  }
  var at = offsets.contains(0) ? 0 : -1;
  var current = 0;
  while (offsets.contains(at)) {
    current++;
    at--;
  }
  return (
    current: current,
    longest: longest,
    longestEnd: longestEnd == null ? null : addDays(today, longestEnd),
  );
}

/// The numbers on the Analytics page.
class JournalStats {
  JournalStats(List<Entry> entries, DateTime today)
    : entries = entries.length,
      days = {for (final e in entries) e.day}.length,
      photos = entries.fold(0, (n, e) => n + e.photos.length),
      wroteToday = entries.any((e) => e.day == today),
      streaks = streaksOf([for (final e in entries) e.day], today) {
    for (var i = 11; i >= 0; i--) {
      months[addMonths(today, -i)] = 0;
    }
    final byYear = <int, YearStat>{};
    final byTag = <String, int>{};
    for (final e in entries) {
      final w = wordCount(e.body);
      words += w;
      weekdays[e.day.weekday - 1]++;
      final month = monthOf(e.day);
      if (months.containsKey(month)) months[month] = months[month]! + 1;
      final y = byYear[e.day.year] ?? (year: e.day.year, entries: 0, words: 0);
      byYear[e.day.year] = (
        year: y.year,
        entries: y.entries + 1,
        words: y.words + w,
      );
      for (final t in e.tags) {
        byTag[t] = (byTag[t] ?? 0) + 1;
      }
      if (first == null || e.day.isBefore(first!)) first = e.day;
    }
    years = byYear.values.toList()..sort((a, b) => b.year - a.year);
    tags =
        (byTag.entries.toList()..sort(
              (a, b) => a.value == b.value
                  ? a.key.compareTo(b.key)
                  : b.value - a.value,
            ))
            .take(8)
            .toList();
  }

  final int entries;
  final int days;
  final int photos;
  final bool wroteToday;
  final Streaks streaks;
  int words = 0;
  DateTime? first;

  /// The last 12 months, oldest first.
  final Map<DateTime, int> months = {};

  /// Monday first.
  final List<int> weekdays = List.filled(7, 0);

  /// Newest first.
  late final List<YearStat> years;

  /// Most used first.
  late final List<MapEntry<String, int>> tags;
}
