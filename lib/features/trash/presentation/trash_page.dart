import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Deleted entries, which can come back for 30 days.
class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final items = store.trash;
    return DriftPage(
      header: const PageHeader(title: 'Trash'),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 64),
      children: [
        Text(
          'Deleted entries stay here for $trashDays days, then they’re gone for '
          'good.',
          style: context.sans(13, line: 20, color: c.faint),
        ),
        if (items.isEmpty)
          const EmptyState(
            icon: DriftIcons.trash,
            title: 'The Trash is empty',
            hint:
                'Entries you delete wait here for a while before they’re gone.',
          ),
        for (final e in items)
          RuledRow(
            vertical: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        longDay(e.day),
                        style: context.sans(13, color: c.faint),
                      ),
                      if (e.title != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            e.title!,
                            style: context.serif(16, weight: FontWeight.w500),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        e.preview.isEmpty ? 'Empty entry' : e.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.serif(15, line: 23, color: c.ink2),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          '${plural(_daysLeft(store, e.deletedAt!), 'day', 'days')} left',
                          if (e.tags.isNotEmpty) e.tags.join('  '),
                        ].join(' · '),
                        style: context.sans(12, color: c.faint),
                      ),
                    ],
                  ),
                ),
                TextAction(
                  'Restore',
                  color: c.ink,
                  weight: FontWeight.w500,
                  padding: const EdgeInsets.fromLTRB(16, 0, 0, 16),
                  onTap: () => store.restoreEntry(e.id),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static int _daysLeft(JournalStore store, DateTime deletedAt) =>
      (trashDays - store.now.difference(deletedAt).inDays).clamp(0, trashDays);
}
