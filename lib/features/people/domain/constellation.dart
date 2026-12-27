import 'package:driftlogapp/core/format/days.dart';

/// The numbers behind the constellation, worked out for any year the slider
/// is on.
class SkyData {
  const SkyData({
    required this.names,
    required this.entries,
    required this.firstYear,
    required this.today,
  });

  final List<String> names;

  /// Entries with at least one person in them, oldest first: the day, and who
  /// is in it as indexes into [names].
  final List<({DateTime day, List<int> who})> entries;

  /// The year of the very first entry, where the slider starts.
  final int firstYear;
  final DateTime today;

  int get lastYear => today.year;
}

class PersonStat {
  int count = 0;
  int inYear = 0;
  DateTime? first;
  DateTime? last;

  /// Every year, whichever one the slider is on.
  final Map<int, int> perYear = {};
}

/// Everyone's counts as they stood at the end of [year], or today for the
/// current one.
class SkyStats {
  SkyStats(SkyData data, int year)
    : asOf = year >= data.lastYear ? data.today : DateTime(year, 12, 31),
      people = [for (final _ in data.names) PersonStat()],
      pair = [for (final _ in data.names) List.filled(data.names.length, 0)] {
    for (final (:day, :who) in data.entries) {
      for (final i in who) {
        final p = people[i];
        p.perYear[day.year] = (p.perYear[day.year] ?? 0) + 1;
        if (day.isAfter(asOf)) continue;
        p.count++;
        p.first ??= day;
        p.last = day;
        if (day.year == year) p.inYear++;
        for (final j in who) {
          if (j != i) pair[i][j]++;
        }
      }
    }
  }

  /// The day the picture is of.
  final DateTime asOf;
  final List<PersonStat> people;

  /// `pair[a][b]` is how many entries have both a and b.
  final List<List<int>> pair;

  int daysSince(int i) => daysBetween(people[i].last!, asOf);

  /// Who shares the most entries with person [i], most first.
  List<({int index, int count})> oftenWith(int i, {int limit = 3}) {
    final out =
        [
          for (final (index, count) in pair[i].indexed)
            if (count > 0) (index: index, count: count),
        ]..sort(
          (a, b) => a.count == b.count ? a.index - b.index : b.count - a.count,
        );
    return out.take(limit).toList();
  }
}

/// An order round the circle that puts people who share entries near each
/// other.
List<int> circleOrder(List<List<int>> pair) {
  if (pair.isEmpty) return [];
  final left = [for (var i = 1; i < pair.length; i++) i];
  final order = [0];
  while (left.isNotEmpty) {
    final from = pair[order.last];
    final best = left.reduce((a, b) => from[b] > from[a] ? b : a);
    order.add(best);
    left.remove(best);
  }
  return order;
}

/// A hue for each place round the circle, with neighbours far apart and no two
/// the same.
List<double> spreadHues(int count) {
  if (count == 0) return [];
  var step = (count * 0.382).round().clamp(1, count);
  while (step.gcd(count) != 1) {
    step++;
  }
  return [for (var k = 0; k < count; k++) (k * step % count) * 360 / count];
}
