import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:material_ui/material_ui.dart';

/// The mood under an entry's date: a dot and its word. Tapping it changes it.
class MoodPicker extends StatelessWidget {
  const MoodPicker(this.entry, {super.key});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mood = entry.mood;
    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<Mood?>(
        tooltip: '',
        position: PopupMenuPosition.under,
        constraints: const BoxConstraints(minWidth: 192),
        borderRadius: BorderRadius.circular(99),
        itemBuilder: (context) => [
          for (final m in Mood.values)
            PopupMenuItem(
              height: 44,
              onTap: () => context.journal.setMood(entry.id, m),
              child: Row(
                children: [
                  ExcludeSemantics(child: MoodDot(m, size: 10)),
                  const SizedBox(width: 12),
                  Text(
                    m.label,
                    style: context.sans(
                      15,
                      weight: m == mood ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          if (mood != null) ...[
            PopupMenuDivider(height: 9, color: c.line),
            PopupMenuItem(
              height: 44,
              onTap: () => context.journal.setMood(entry.id, null),
              child: Text('No mood', style: context.sans(15, color: c.muted)),
            ),
          ],
        ],
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 9, 12, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: MoodDot(mood, size: 8)),
              const SizedBox(width: 8),
              Text(
                mood?.label ?? 'Add a mood',
                semanticsLabel: mood == null
                    ? 'Add a mood'
                    : 'Mood: ${mood.label}. Change',
                style: context.sans(13, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
