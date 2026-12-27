import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/disclosure.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/thread_links.dart';
import 'package:driftlogapp/features/storylines/domain/story_span.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One storyline as a timeline of its entries, oldest first.
class StorylinePage extends StatelessWidget {
  const StorylinePage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final s = store.storyline(id);
    const header = PageHeader(backLabel: 'Storylines');
    if (s == null) {
      return const DriftPage(
        header: header,
        children: [EmptyState(title: 'This storyline is gone')],
      );
    }
    final entries = store.entriesIn(s);
    final people = {for (final e in entries) ...store.peopleIn(e)}.toList();

    return DriftPage(
      header: header,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 64),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: c.chip),
                borderRadius: BorderRadius.circular(99),
              ),
              child: StoryMark(open: s.open, withLabel: true),
            ),
            Text(
              storySpan(s, entries),
              style: context.sans(12, color: c.faint),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            s.name,
            style: context.serif(
              28,
              line: 36,
              weight: FontWeight.w500,
              spacing: -0.01,
            ),
          ),
        ),
        if (s.summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              s.summary,
              style: context.serif(15, line: 24, color: c.ink2),
            ),
          ),
        if (people.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const CapLabel('People'),
                const SizedBox(width: 12),
                Expanded(child: PeopleLinks(people)),
              ],
            ),
          ),
        const SizedBox(height: 20),
        if (entries.isEmpty)
          Text(
            'No entries in it yet.',
            style: context.sans(14, color: c.faint),
          ),
        for (final (i, e) in entries.indexed)
          _Step(e, first: i == 0, last: i == entries.length - 1),
        const SizedBox(height: 16),
        Divider(height: 25, thickness: 1, color: c.line),
        Disclosure(
          label: 'Edit storyline',
          builder: (context, close) => _EditForm(storyline: s, onSaved: close),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.entry, {required this.first, required this.last});

  final Entry entry;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    return Press.row(
      onTap: () => context.push(Routes.entry(e.id)),
      child: Stack(
        children: [
          Positioned(
            left: 5,
            width: 1,
            top: first ? 8 : 0,
            bottom: last ? 24 : 0,
            child: ColoredBox(color: c.chip),
          ),
          Positioned(
            left: 0,
            top: 3,
            child: Container(
              width: 17,
              height: 17,
              margin: const EdgeInsets.only(left: 0),
              transform: Matrix4.translationValues(-3, 0, 0),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.paper, shape: BoxShape.circle),
              child: MoodDot(e.mood, size: 11),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, bottom: 16),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shortDay(e.day),
                    style: context.sans(11, color: c.faint),
                  ),
                  Text(
                    e.title ?? (e.preview.isEmpty ? 'Untitled' : e.preview),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.serif(16, line: 22, weight: FontWeight.w500),
                  ),
                  if (e.title != null && e.preview.isNotEmpty)
                    Text(
                      e.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.serif(14, line: 20, color: c.muted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditForm extends StatefulWidget {
  const _EditForm({required this.storyline, required this.onSaved});

  final Storyline storyline;
  final VoidCallback onSaved;

  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  late final _name = TextEditingController(text: widget.storyline.name);
  late final _summary = TextEditingController(text: widget.storyline.summary);
  late bool _finished = !widget.storyline.open;

  @override
  void dispose() {
    _name.dispose();
    _summary.dispose();
    super.dispose();
  }

  void _save() {
    final s = widget.storyline;
    final name = _name.text.trim();
    context.journal.saveStoryline(
      Storyline(
        id: s.id,
        name: name.isEmpty ? s.name : name,
        summary: _summary.text.trim(),
        open: !_finished,
        entryIds: s.entryIds,
      ),
    );
    widget.onSaved();
  }

  Future<void> _delete() async {
    final s = widget.storyline;
    final store = context.journal;
    final yes = await confirm(
      context,
      'Delete the storyline “${s.name}”? The entries stay.',
      action: 'Delete',
      danger: true,
    );
    if (!yes || !mounted) return;
    goBack(context);
    store.deleteStoryline(s.id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DriftField(controller: _name, label: 'Name', maxLength: 80),
        const SizedBox(height: 12),
        DriftField(
          controller: _summary,
          label: 'Summary',
          hint: 'What it’s about',
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text('Finished', style: context.sans(15)),
              ),
            ),
            DriftSwitch(
              label: 'Finished',
              value: _finished,
              onChanged: (v) => setState(() => _finished = v),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            PillButton.filled('Save', height: 40, fontSize: 14, onTap: _save),
            const Spacer(),
            TextAction(
              'Delete',
              color: context.colors.danger,
              padding: const EdgeInsets.all(12),
              onTap: _delete,
            ),
          ],
        ),
      ],
    );
  }
}
