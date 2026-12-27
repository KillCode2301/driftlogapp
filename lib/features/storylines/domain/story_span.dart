import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/models.dart';

/// "Since 25 Oct 2026 · 4 entries", or "12 Oct 2026 to 31 Oct 2026 · 4 entries"
/// once finished. [entries] run oldest first.
String storySpan(Storyline s, List<Entry> entries) {
  final count = plural(entries.length, 'entry', 'entries');
  if (entries.isEmpty) return count;
  final first = shortDay(entries.first.day);
  final last = shortDay(entries.last.day);
  final span = s.open
      ? 'Since $first'
      : first == last
      ? first
      : '$first to $last';
  return '$span · $count';
}
