import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/disclosure.dart';
import 'package:driftlogapp/core/widgets/entry_rows.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/photo_viewer.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/thread_links.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _shown = 30;

/// One person: who they are, how things have been, and the entries they're in.
class PersonPage extends StatelessWidget {
  const PersonPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final person = store.tag(id);
    const header = PageHeader(backLabel: 'People');
    if (person == null) {
      return const DriftPage(
        header: header,
        children: [EmptyState(title: 'This person isn’t in your journal')],
      );
    }
    final entries = store.tagged(person.name);
    final moods = [for (final e in entries.take(12)) e.mood].reversed.toList();
    final storylines = store.storylinesOf(entries);
    final oftenWith = store.oftenWith(person);

    return DriftPage(
      header: header,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 64),
      children: [
        Row(
          children: [
            Monogram(person.name, size: 56),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      person.name,
                      style: context.serif(
                        28,
                        line: 34,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      plural(entries.length, 'entry', 'entries'),
                      if (entries.isNotEmpty)
                        'last on ${shortDay(entries.first.day)}',
                    ].join(' · '),
                    style: context.sans(13, color: c.faint),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _Cards(
          children: [
            _NoteCard(
              label: 'About',
              text: person.about,
              at: person.aboutAt,
              empty:
                  'No about card yet. Claude writes a few lines on who '
                  '${person.name} is to you, or write your own.',
              write: 'Write about them',
              onSave: (text) => store.saveAbout(id, text),
            ),
            _NoteCard(
              label: 'Lately',
              text: person.lately,
              at: person.latelyAt,
              empty:
                  'No note yet. Claude adds one from your recent entries, or '
                  'write your own.',
              write: 'Write a note',
              onSave: (text) => store.saveLately(id, text),
            ),
          ],
        ),
        if (moods.isNotEmpty) ...[
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              CapLabel('Mood when ${person.name} is in it'),
              MoodDots(
                moods,
                size: 8,
                label: 'Moods of the last ${moods.length} entries',
              ),
            ],
          ),
        ],
        if (storylines.isNotEmpty) ...[
          const SizedBox(height: 20),
          const CapLabel('Storylines'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in storylines)
                Press(
                  onTap: () => context.push(Routes.storyline(s.id)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.chip),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StoryMark(open: s.open),
                        const SizedBox(width: 6),
                        Flexible(child: Text(s.name, style: context.sans(13))),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (oftenWith.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const CapLabel('Often with'),
              const SizedBox(width: 12),
              Expanded(child: PeopleLinks(oftenWith)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        const CapLabel('Entries', ruled: true),
        for (final e in entries.take(_shown)) MiniRow(e),
        if (entries.length > _shown)
          Align(
            alignment: Alignment.centerLeft,
            child: TextAction(
              'All ${entries.length} entries',
              size: 14,
              underline: true,
              padding: const EdgeInsets.symmetric(vertical: 16),
              onTap: () => context.push(Routes.tagged(person.name)),
            ),
          ),
      ],
    );
  }
}

/// Cards side by side: swipe between them. The first shows when the page
/// opens, and the row is as tall as the tallest one.
class _Cards extends StatefulWidget {
  const _Cards({required this.children});

  final List<Widget> children;

  @override
  State<_Cards> createState() => _CardsState();
}

class _CardsState extends State<_Cards> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) {
              if (n.metrics.axis != Axis.horizontal) return false;
              final at = (n.metrics.pixels / box.maxWidth).round();
              if (at != _at) setState(() => _at = at);
              return true;
            },
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              physics: const PageScrollPhysics(),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final child in widget.children)
                      SizedBox(
                        width: box.maxWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: child,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          PageDots(
            count: widget.children.length,
            at: _at,
            color: c.ink,
            rest: c.chip,
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatefulWidget {
  const _NoteCard({
    required this.label,
    required this.text,
    required this.at,
    required this.empty,
    required this.write,
    required this.onSave,
  });

  final String label;
  final String? text;
  final DateTime? at;
  final String empty;
  final String write;
  final ValueChanged<String> onSave;

  @override
  State<_NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<_NoteCard> {
  late final _field = TextEditingController(text: widget.text);

  /// Follows a note changed elsewhere, unless this one is being rewritten.
  @override
  void didUpdateWidget(_NoteCard old) {
    super.didUpdateWidget(old);
    if (widget.text != old.text && _field.text == (old.text ?? '')) {
      _field.text = widget.text ?? '';
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = widget.text;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: CapLabel(widget.label)),
              if (widget.at != null)
                Text(
                  shortDay(widget.at!),
                  style: context.sans(11, color: c.faint),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text ?? widget.empty,
            style: text == null
                ? context.sans(14, color: c.faint)
                : context.serif(15, line: 24, color: c.ink2),
          ),
          Disclosure(
            label: text == null ? widget.write : 'Edit',
            builder: (context, close) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DriftField(
                  controller: _field,
                  label: widget.label,
                  serif: true,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 600,
                ),
                const SizedBox(height: 8),
                PillButton.filled(
                  'Save',
                  height: 40,
                  fontSize: 14,
                  onTap: () {
                    widget.onSave(_field.text.trim());
                    close();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
