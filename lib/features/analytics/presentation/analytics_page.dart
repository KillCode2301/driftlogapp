import 'dart:math' as math;

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/features/analytics/presentation/charts.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The journal in numbers.
class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.journal.stats;
    if (s.entries == 0) {
      return const DriftPage(
        heading: 'Analytics',
        children: [
          EmptyState(
            icon: DriftIcons.chart,
            title: 'Nothing to count yet',
            hint: 'Once you’ve written a few entries, your numbers will show up here.',
          ),
        ],
      );
    }

    final (:current, :longest, :longestEnd) = s.streaks;
    final monthTotal = s.months.values.fold(0, (a, b) => a + b);
    final topDay = s.weekdays.indexOf(s.weekdays.reduce(math.max));
    final topYear = s.years.map((y) => y.entries).reduce(math.max);
    String entries(int n) => plural(n, 'entry', 'entries');
    String days(int n) => plural(n, 'day', 'days');

    return DriftPage(
      heading: 'Analytics',
      subheading: 'Since ${monthLabel(s.first!)}',
      children: [
        const SizedBox(height: 24),
        _TileRow(
          _Tile('Entries', thousands(s.entries), 'On ${days(s.days)}'),
          _Tile(
            'Words',
            thousands(s.words),
            'About ${thousands((s.words / s.entries).round())} an entry',
          ),
        ),
        const SizedBox(height: 10),
        _TileRow(
          _Tile(
            'Current streak',
            days(current),
            current == 0
                ? 'Write today to start one'
                : s.wroteToday
                ? 'Including today'
                : 'Write today to keep it going',
          ),
          _Tile(
            'Longest streak',
            days(longest),
            current > 0 && current == longest
                ? 'This is it'
                : 'Ended ${shortDay(longestEnd!)}',
          ),
        ),
        if (s.photos > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '${plural(s.photos, 'photo', 'photos')} across your entries',
              style: context.sans(13, color: context.colors.faint),
            ),
          ),
        _Section(
          'Entries per month',
          BarChart(
            say: entries,
            summary: 'Last 12 months · ${entries(monthTotal)}',
            bars: [
              for (final MapEntry(key: month, value: n) in s.months.entries)
                (label: monthName(month)[0], name: monthLabel(month), value: n),
            ],
          ),
        ),
        _Section(
          'Day of the week',
          BarChart(
            height: 80,
            say: entries,
            summary: 'Most often on ${weekdayNames[topDay]}s',
            bars: [
              for (final (i, n) in s.weekdays.indexed)
                (
                  label: weekdayNames[i].substring(0, 3),
                  name: '${weekdayNames[i]}s',
                  value: n,
                ),
            ],
          ),
        ),
        if (s.years.length > 1)
          _Section(
            'By year',
            Column(
              children: [
                for (final y in s.years)
                  MeterRow(
                    label: '${y.year}',
                    share: y.entries / topYear,
                    text: entries(y.entries),
                    detail: '${thousands(y.words)} words',
                  ),
              ],
            ),
          ),
        if (s.tags.isNotEmpty)
          _Section(
            'Most used tags',
            Column(
              children: [
                for (final t in s.tags)
                  MeterRow(
                    label: t.key,
                    share: t.value / s.tags.first.value,
                    text: thousands(t.value),
                    onTap: () => context.push(Routes.tagged(t.key)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow(this.a, this.b);

  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.hint);

  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CapLabel(label),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: context.serif(
                30,
                line: 36,
                weight: FontWeight.w500,
                spacing: -0.01,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(hint, style: context.sans(12, color: c.faint)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CapLabel(title, size: 12),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
