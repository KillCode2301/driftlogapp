import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/features/storylines/domain/story_span.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Threads that run through several entries, open ones first.
class StorylinesPage extends StatelessWidget {
  const StorylinesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final all = context.journal.storylines;
    final open = all.where((s) => s.open).toList();
    final done = all.where((s) => !s.open).toList();
    return DriftPage(
      heading: 'Storylines',
      subheading:
          'Threads that run through your entries. Claude suggests them while '
          'drafting, and you say yes.',
      children: [
        if (all.isEmpty)
          const EmptyState(
            title: 'No storylines yet',
            hint:
                'Ask Claude to find the threads in your journal, or to start one '
                'for something you’re in the middle of.',
          ),
        if (open.isNotEmpty) ...[
          const SizedBox(height: 20),
          CapLabel('Open · ${open.length}', ruled: true),
          for (final s in open) _Card(s),
        ],
        if (done.isNotEmpty) ...[
          const SizedBox(height: 24),
          CapLabel('Finished · ${done.length}', ruled: true),
          for (final s in done) _Card(s),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.storyline);

  final Storyline storyline;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = storyline;
    final entries = context.journal.entriesIn(s);
    final recent = entries.skip(entries.length > 12 ? entries.length - 12 : 0);
    return Press.row(
      onTap: () => context.push(Routes.storyline(s.id)),
      child: RuledRow(
        vertical: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.name,
                    style: context.serif(18, line: 24, weight: FontWeight.w500),
                  ),
                ),
                StoryMark(open: s.open, withLabel: true),
              ],
            ),
            if (s.summary.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  s.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.sans(14, line: 20, color: c.muted),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  storySpan(s, entries),
                  style: context.sans(12, color: c.faint),
                ),
                MoodDots([
                  for (final e in recent) e.mood,
                ], label: 'Moods along the way'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
