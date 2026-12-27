import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/date_picker.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/month_header.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/special_tiles.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One month at a time, by arrows or a swipe, with a mood dot for each entry.
/// Tapping a day opens its entries underneath.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime? _month;
  DateTime? _selected;
  bool _forward = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final today = store.today;
    final byDay = store.byDay;
    final thisMonth = monthOf(today);
    final months = [thisMonth, for (final d in byDay.keys) monthOf(d)]..sort();
    final (min, max) = (months.first, months.last);
    final month = _month ?? thisMonth;
    final selected = _selected ?? today;
    final entries = byDay[selected] ?? const <Entry>[];
    final total = byDay.entries
        .where((e) => monthOf(e.key) == month)
        .fold(0, (n, e) => n + e.value.length);

    void show(DateTime to) {
      if (to.isBefore(min) || to.isAfter(max)) return;
      setState(() {
        _forward = to.isAfter(month);
        _month = to;
      });
    }

    return DriftPage(
      heading: 'Calendar',
      children: [
        const SizedBox(height: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 150) show(addMonths(month, v < 0 ? 1 : -1));
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MonthTitle(month),
                          const SizedBox(height: 2),
                          CapLabel(plural(total, 'entry', 'entries')),
                        ],
                      ),
                    ),
                    if (month != thisMonth)
                      TextAction(
                        'Today',
                        padding: const EdgeInsets.all(12),
                        onTap: () => show(thisMonth),
                      ),
                    IconAction(
                      icon: DriftIcons.back,
                      size: 20,
                      label: 'Previous month',
                      onTap: month.isAfter(min)
                          ? () => show(addMonths(month, -1))
                          : null,
                    ),
                    IconAction(
                      icon: DriftIcons.forward,
                      size: 20,
                      label: 'Next month',
                      onTap: month.isBefore(max)
                          ? () => show(addMonths(month, 1))
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ClipRect(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: driftCurve,
                  // Only the arriving month moves; the old one goes at once.
                  reverseDuration: Duration.zero,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: Offset(_forward ? 0.07 : -0.07, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: MonthGrid(
                    key: ValueKey(month),
                    month: month,
                    rowHeight: 46,
                    dayBuilder: (day) => _Day(
                      day: day,
                      entries: byDay[day] ?? const [],
                      selected: day == selected,
                      today: today,
                      onTap: () => setState(() => _selected = day),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Rise(
          key: ValueKey(selected),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CapLabel(chipDay(selected, today.year), size: 12),
                if (entries.isEmpty)
                  EmptyState(
                    compact: true,
                    icon: DriftIcons.pen,
                    title: 'Nothing written this day',
                    action: PillButton.outlined(
                      'Write one',
                      height: 40,
                      onTap: () => context.push(Routes.newEntry(selected)),
                    ),
                  ),
                for (final (i, e) in entries.indexed)
                  specialTile(e, compact: true) ??
                      _DayEntry(e, last: i == entries.length - 1),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.entries,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final DateTime day;
  final List<Entry> entries;
  final bool selected;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isToday = day == today;
    return Press(
      onTap: onTap,
      selected: selected,
      label: [
        chipDay(day, today.year),
        if (entries.isNotEmpty) plural(entries.length, 'entry', 'entries'),
      ].join(', '),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? c.ink : null,
          border: isToday && !selected ? Border.all(color: c.chip) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.3),
              style: context.sans(
                15,
                line: 21,
                color: selected
                    ? c.paper
                    : day.isAfter(today)
                    ? c.faint
                    : c.ink,
                weight: isToday ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final e in entries.take(3))
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: e.mood == null && selected
                            ? c.paper
                            : Mood.colorOf(e.mood, c),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayEntry extends StatelessWidget {
  const _DayEntry(this.entry, {required this.last});

  final Entry entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    return Press.row(
      onTap: () => context.push(Routes.entry(e.id)),
      child: RuledRow(
        last: last,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (e.title != null || e.mood != null)
              Row(
                children: [
                  if (e.mood != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: MoodDot(e.mood),
                    ),
                  Expanded(
                    child: Text(
                      e.title ?? '',
                      style: context.serif(16, weight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            Text(
              e.preview.isEmpty ? 'Empty entry' : e.preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.serif(15, line: 23, color: c.ink2),
            ),
            if (e.tags.isNotEmpty || e.via != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [
                    ?e.via,
                    if (e.tags.isNotEmpty) e.tags.join('  '),
                  ].join(' · '),
                  style: context.sans(12, color: c.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
