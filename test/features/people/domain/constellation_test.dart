import 'package:driftlogapp/features/people/domain/constellation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = SkyData(
    names: const ['A', 'B', 'C'],
    firstYear: 2024,
    today: DateTime(2026, 6),
    entries: [
      (day: DateTime(2024, 3), who: const [0]),
      (day: DateTime(2025, 3), who: const [0, 1]),
      (day: DateTime(2026, 3), who: const [0, 1, 2]),
    ],
  );

  test('counts stop at the end of the chosen year', () {
    final s = SkyStats(data, 2025);
    expect(s.asOf, DateTime(2025, 12, 31));
    expect([for (final p in s.people) p.count], [2, 1, 0]);
    expect(s.people[0].inYear, 1);
    expect(s.people[0].last, DateTime(2025, 3));
    // The bars show every year all the same.
    expect(s.people[0].perYear, {2024: 1, 2025: 1, 2026: 1});
  });

  test('oftenWith puts the most shared first', () {
    final s = SkyStats(data, 2026);
    expect(s.oftenWith(0), [(index: 1, count: 2), (index: 2, count: 1)]);
    expect(SkyStats(data, 2024).oftenWith(0), isEmpty);
  });

  test('circleOrder and spreadHues cover everyone once', () {
    expect(circleOrder(SkyStats(data, 2026).pair), [0, 1, 2]);
    expect(circleOrder([]), isEmpty);
    for (var n = 0; n <= 12; n++) {
      expect(spreadHues(n).toSet(), hasLength(n));
    }
  });
}
