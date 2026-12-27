import 'dart:async';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Earlier versions of an entry, newest first.
class HistoryPage extends StatefulWidget {
  const HistoryPage(this.entryId, {super.key});

  final String entryId;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Revision>? _revisions;
  String? _problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_revisions == null && _problem == null) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final all = await context.journal.revisions(widget.entryId);
      if (mounted) setState(() => _revisions = all);
    } on JournalProblem catch (e) {
      if (mounted) setState(() => _problem = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final revisions = _revisions;

    Future<void> restore(Revision r) async {
      final yes = await confirm(
        context,
        'Put this version back? The current text is kept in the history.',
        action: 'Restore',
      );
      if (!yes || !context.mounted) return;
      final done = await attempt(
        context,
        () => store.restoreRevision(widget.entryId, r.id),
      );
      if (done && context.mounted) goBack(context);
    }

    return DriftPage(
      header: const PageHeader(title: 'Version history'),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 64),
      children: [
        Text(
          'A copy is kept each time another app or a new editing session '
          'changes this entry. The last 20 are kept.',
          style: context.sans(13, line: 20, color: c.faint),
        ),
        if (_problem case final problem?)
          EmptyState(
            icon: DriftIcons.history,
            title: 'Can’t show the history',
            hint: problem,
          )
        else if (revisions == null)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text('Loading…', style: context.sans(13, color: c.faint)),
          )
        else if (revisions.isEmpty)
          const EmptyState(
            icon: DriftIcons.history,
            title: 'No earlier versions yet',
            hint:
                'When this entry changes, the version before it is kept here.',
          ),
        for (final r in revisions ?? const <Revision>[])
          RuledRow(
            vertical: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${stamp(r.at)} · replaced by ${_by(r)}',
                        style: context.sans(13, color: c.faint),
                      ),
                    ),
                    TextAction(
                      'Restore',
                      color: c.ink,
                      weight: FontWeight.w500,
                      padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
                      onTap: () => restore(r),
                    ),
                  ],
                ),
                if (r.title != null)
                  Text(
                    r.title!,
                    style: context.serif(16, weight: FontWeight.w500),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    r.body.isEmpty ? 'Empty' : previewOf(r.body, 240),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.serif(15, line: 23, color: c.ink2),
                  ),
                ),
                if (r.tags.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      r.tags.join('  '),
                      style: context.sans(12, color: c.muted),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static String _by(Revision r) =>
      sourceLabel(r.replacedBy, r.client)?.replaceFirst('via ', '') ??
      'you in the app';
}
