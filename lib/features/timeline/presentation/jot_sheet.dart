import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Quick notes about today, which the day's entry is drafted from. True when
/// a note was saved.
Future<bool> showJotSheet(BuildContext context) async =>
    await showDriftSheet<bool>(context, (_) => const _JotSheet()) ?? false;

class _JotSheet extends StatefulWidget {
  const _JotSheet();

  @override
  State<_JotSheet> createState() => _JotSheetState();
}

class _JotSheetState extends State<_JotSheet> {
  final _text = TextEditingController();
  String? _fresh;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    final jot = context.journal.addJot(body);
    setState(() {
      _fresh = jot.id;
      _text.clear();
    });
    // Long enough to see the note land in the list.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) Navigator.pop(context, true);
  }

  void _writeEntry() {
    final router = GoRouter.of(context);
    Navigator.pop(context, false);
    router.push(Routes.newEntry());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final jots = store.jots;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, typing ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    'Jot for today',
                    style: context.serif(20, weight: FontWeight.w500),
                  ),
                ),
                Text(
                  weekdayDay(store.today),
                  style: context.sans(12, color: c.faint),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Rise(
              delay: const Duration(milliseconds: 200),
              child: DriftField(
                key: const Key('jot'),
                controller: _text,
                autofocus: true,
                serif: true,
                label: 'Note',
                hint: 'What’s worth remembering?',
                minLines: 3,
                maxLines: 6,
                maxLength: 4000,
                fill: c.paper,
              ),
            ),
            const SizedBox(height: 10),
            Rise(
              delay: const Duration(milliseconds: 260),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextAction(
                        'Write an entry yourself',
                        underline: true,
                        onTap: _writeEntry,
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: _text,
                    builder: (_, _) => PillButton.filled(
                      'Save note',
                      height: 44,
                      onTap: _text.text.trim().isEmpty ? null : _save,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CapLabel(
              'Today · ${plural(jots.length, 'note', 'notes')}',
              ruled: true,
            ),
            if (jots.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nothing yet today.',
                  style: context.sans(13, color: c.faint),
                ),
              ),
            for (final j in jots)
              _FreshRow(
                key: ValueKey(j.id),
                fresh: j.id == _fresh,
                child: RuledRow(
                  vertical: 6,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: SizedBox(
                          width: 52,
                          child: Text(
                            clockTime(j.at),
                            style: context.sans(
                              14,
                              color: c.faint,
                              tabular: true,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Text(
                            j.body,
                            style: context.sans(14, color: c.ink2),
                          ),
                        ),
                      ),
                      Press(
                        label: 'Delete note',
                        onTap: () => store.deleteJot(j.id),
                        child: SizedBox(
                          width: 40,
                          height: 32,
                          child: Center(
                            child: DriftIcon(
                              DriftIcons.close,
                              size: 14,
                              color: c.faint,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Claude reads these when it drafts the day’s entry for you to look over.',
                style: context.sans(12, line: 18, color: c.faint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lights up a note that was just saved.
class _FreshRow extends StatelessWidget {
  const _FreshRow({super.key, required this.fresh, required this.child});

  final bool fresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!fresh) return child;
    return TweenAnimationBuilder(
      tween: Tween(begin: 1.0, end: 0.0),
      duration: const Duration(milliseconds: 900),
      builder: (context, u, child) => ColoredBox(
        color: context.colors.tag.withValues(alpha: u),
        child: child,
      ),
      child: child,
    );
  }
}
