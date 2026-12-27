import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Everyone in the journal, those with a "lately" note first.
class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final people = context.journal.people;
    final noted = [
      for (final p in people)
        if (p.lately != null) p,
    ];
    final rest = [
      for (final p in people)
        if (p.lately == null) p,
    ];
    return DriftPage(
      header: PageHeader(
        actions: [
          if (people.isNotEmpty)
            IconAction(
              icon: DriftIcons.constellation,
              label: 'Constellation',
              onTap: () => context.push(Routes.constellation),
            ),
        ],
      ),
      heading: 'People',
      subheading:
          '${plural(people.length, 'person', 'people')} · from your person tags',
      children: [
        if (people.isEmpty)
          EmptyState(
            title: 'No people yet',
            hint:
                'In Tags, tap Person next to someone’s name to give them a page. '
                'Claude can do it too.',
            action: PillButton.outlined(
              'Open Tags',
              height: 40,
              onTap: () => context.push(Routes.tags),
            ),
          ),
        if (noted.isNotEmpty) ...[
          const SizedBox(height: 20),
          const CapLabel('Written about lately', ruled: true),
          for (final p in noted) _NotedPerson(p),
        ],
        if (rest.isNotEmpty) ...[
          SizedBox(height: noted.isEmpty ? 20 : 24),
          CapLabel(noted.isEmpty ? 'Everyone' : 'Everyone else', ruled: true),
          for (final p in rest) _Person(p),
        ],
      ],
    );
  }
}

class _NotedPerson extends StatelessWidget {
  const _NotedPerson(this.person);

  final Tag person;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entries = context.journal.tagged(person.name);
    return Press.row(
      onTap: () => context.push(Routes.person(person.id)),
      child: RuledRow(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Monogram(person.name),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          person.name,
                          style: context.serif(
                            17,
                            line: 24,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        plural(entries.length, 'entry', 'entries'),
                        style: context.sans(12, color: c.faint),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    person.lately!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.sans(13, line: 19, color: c.muted),
                  ),
                  const SizedBox(height: 8),
                  MoodDots([
                    for (final e in entries.take(12).toList().reversed) e.mood,
                  ], label: 'Recent moods'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person(this.person);

  final Tag person;

  @override
  Widget build(BuildContext context) {
    final count = context.journal.tagged(person.name).length;
    return Press.row(
      onTap: () => context.push(Routes.person(person.id)),
      child: RuledRow(
        vertical: 10,
        child: Row(
          children: [
            Monogram(person.name, size: 32),
            const SizedBox(width: 14),
            Expanded(child: Text(person.name, style: context.sans(15))),
            Text(
              plural(count, 'entry', 'entries'),
              style: context.sans(12, color: context.colors.faint),
            ),
          ],
        ),
      ),
    );
  }
}
