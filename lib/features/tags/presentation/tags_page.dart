import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every tag, with ways to rename, merge or delete it and to make it a person.
class TagsPage extends StatelessWidget {
  const TagsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tags = context.journal.tags;
    return DriftPage(
      header: const PageHeader(title: 'Tags'),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 64),
      children: [
        if (tags.isEmpty)
          const EmptyState(
            icon: DriftIcons.tag,
            title: 'No tags yet',
            hint: 'Add them while you write, and they’ll gather here.',
          ),
        for (final t in tags) _TagRow(t, key: ValueKey(t.id)),
      ],
    );
  }
}

enum _Mode { view, rename, merge }

class _TagRow extends StatefulWidget {
  const _TagRow(this.tag, {super.key});

  final Tag tag;

  @override
  State<_TagRow> createState() => _TagRowState();
}

class _TagRowState extends State<_TagRow> {
  _Mode _mode = _Mode.view;
  late final _name = TextEditingController(text: widget.tag.name);
  String? _into;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _show(_Mode mode) => setState(() {
    _mode = mode;
    _name.text = widget.tag.name;
  });

  void _rename() {
    context.journal.renameTag(widget.tag.id, _name.text);
    // Taking another tag's name merges this one away.
    if (mounted) _show(_Mode.view);
  }

  Future<void> _delete() async {
    final store = context.journal;
    final yes = await confirm(
      context,
      'Delete the tag “${widget.tag.name}”? The entries stay; only the tag '
      'comes off them.',
      action: 'Delete',
      danger: true,
    );
    if (yes) store.deleteTag(widget.tag.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final t = widget.tag;
    final entries = store.tagged(t.name);
    final others = {
      for (final o in store.tags)
        if (o.id != t.id) o.id: o.name,
    };
    final into = others.containsKey(_into) ? _into! : others.keys.firstOrNull;

    return RuledRow(
      vertical: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Press.row(
            onTap: () => context.push(Routes.tagged(t.name)),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.name, style: context.sans(15)),
                  Text(
                    [
                      plural(entries.length, 'entry', 'entries'),
                      if (entries.isNotEmpty)
                        '${shortDay(entries.last.day)} to '
                            '${shortDay(entries.first.day)}',
                    ].join(' · '),
                    style: context.sans(12, color: c.faint),
                  ),
                ],
              ),
            ),
          ),
          switch (_mode) {
            _Mode.view => Wrap(
              spacing: 18,
              children: [
                Semantics(
                  toggled: t.person,
                  child: TextAction(
                    t.person ? 'Person ✓' : 'Person',
                    color: t.person ? c.ink : c.muted,
                    weight: t.person ? FontWeight.w500 : FontWeight.w400,
                    onTap: () => store.setPerson(t.id, person: !t.person),
                  ),
                ),
                TextAction('Rename', onTap: () => _show(_Mode.rename)),
                if (others.isNotEmpty)
                  TextAction('Merge', onTap: () => _show(_Mode.merge)),
                TextAction('Delete', color: c.danger, onTap: _delete),
              ],
            ),
            _Mode.rename => _form(
              field: DriftField(
                controller: _name,
                label: 'New name for ${t.name}',
                autofocus: true,
                maxLength: 40,
                action: TextInputAction.done,
                onSubmitted: (_) => _rename(),
              ),
              action: 'Save',
              onDone: _rename,
            ),
            _Mode.merge => _form(
              field: SelectField(
                label: 'Merge into',
                value: into!,
                options: others,
                onChanged: (id) => setState(() => _into = id),
              ),
              action: 'Merge',
              onDone: () => store.mergeTag(t.id, into),
            ),
          },
        ],
      ),
    );
  }

  Widget _form({
    required Widget field,
    required String action,
    required VoidCallback onDone,
  }) {
    const padding = EdgeInsets.symmetric(horizontal: 8, vertical: 12);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (_mode == _Mode.merge) ...[
            Text(
              'Merge into',
              style: context.sans(13, color: context.colors.faint),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(child: field),
          const SizedBox(width: 4),
          TextAction(
            action,
            size: 14,
            color: context.colors.ink,
            weight: FontWeight.w500,
            padding: padding,
            onTap: onDone,
          ),
          TextAction(
            'Cancel',
            size: 14,
            padding: padding,
            onTap: () => _show(_Mode.view),
          ),
        ],
      ),
    );
  }
}
