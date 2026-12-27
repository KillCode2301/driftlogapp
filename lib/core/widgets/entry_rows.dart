import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The day number and weekday at the start of a row.
class DayMark extends StatelessWidget {
  const DayMark(this.day, {super.key, this.size = 24});

  final DateTime day;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('${day.day}', style: context.serif(size, line: size + 4)),
        Text(
          shortWeekday(day),
          style: context.sans(11, color: context.colors.faint),
        ),
      ],
    );
  }
}

/// An entry on the timeline: its day, title, first lines, tags and photo.
class EntryRow extends StatelessWidget {
  const EntryRow(this.entry, {super.key});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    final preview = e.preview;
    return Press.row(
      onTap: () => context.push(Routes.entry(e.id)),
      child: RuledRow(
        vertical: 18,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  DayMark(e.day),
                  if (e.mood != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: MoodDot(e.mood),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (e.title != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        e.title!,
                        style: context.serif(
                          17,
                          line: 24,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  Text(
                    preview.isNotEmpty
                        ? preview
                        : e.photos.isEmpty
                        ? 'Empty entry'
                        : plural(e.photos.length, 'photo', 'photos'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.serif(
                      15,
                      line: 23,
                      color: preview.isEmpty ? c.faint : c.ink2,
                      italic: preview.isEmpty,
                    ),
                  ),
                  if (e.tags.isNotEmpty || e.via != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final t in e.tags)
                            Text(t, style: context.sans(12, color: c.muted)),
                          if (e.via != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: c.chip),
                              ),
                              child: Text(
                                e.via!,
                                style: context.sans(11, color: c.faint),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (e.photos.isNotEmpty) ...[
              const SizedBox(width: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox.square(
                  dimension: 64,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PhotoImage(e.photos.first),
                      if (e.photos.length > 1)
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${e.photos.length}',
                              style: context.sans(
                                10,
                                line: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One entry as a single line: day, title and mood.
class MiniRow extends StatelessWidget {
  const MiniRow(this.entry, {super.key});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    return Press.row(
      onTap: () => context.push(Routes.entry(entry.id)),
      child: RuledRow(
        vertical: 12,
        child: Row(
          children: [
            SizedBox(width: 36, child: DayMark(entry.day, size: 20)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                entry.title ??
                    (entry.body.isEmpty ? 'Untitled' : entry.preview),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.serif(16, line: 22, weight: FontWeight.w500),
              ),
            ),
            if (entry.mood != null)
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: MoodDot(entry.mood, size: 8),
              ),
          ],
        ),
      ),
    );
  }
}
