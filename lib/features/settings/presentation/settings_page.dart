import 'dart:async';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Appearance, shared links, backups and who has used the journal. Importing
/// is done on the web.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SettingsInfo? _info;
  String? _problem;
  bool _asked = false;
  bool _exporting = false;
  bool _testing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final info = await context.journal.settings();
      if (!mounted) return;
      setState(() {
        _info = info;
        _problem = null;
      });
    } on JournalProblem catch (e) {
      if (mounted) setState(() => _problem = e.message);
    }
  }

  Future<void> _export() async {
    final store = context.journal;
    setState(() => _exporting = true);
    await attempt(context, () async {
      final file = await store.export();
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    });
    if (mounted) setState(() => _exporting = false);
  }

  Future<void> _testRestore() async {
    final store = context.journal;
    setState(() => _testing = true);
    if (await attempt(context, store.runRestoreTest)) await _load();
    if (mounted) setState(() => _testing = false);
  }

  String get _backups => switch (_info) {
    null => _problem ?? 'Loading…',
    SettingsInfo(backups: null) =>
      'Backups start once Neon object storage is set up.',
    SettingsInfo(:final backups?) when backups.latest == null =>
      'No copy has been made yet.',
    SettingsInfo(:final backups?) =>
      'Latest copy ${backups.latest}. ${backups.daily} nightly and '
          '${backups.monthly} monthly copies kept.',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final count = store.entries.length;
    final shared = [
      for (final e in store.entries)
        for (final s in e.shares) (entry: e, link: s),
    ];
    final note = context.sans(13, color: c.faint);
    final info = _info;
    void onWeb() => openLink(context, '${store.origin}/settings');

    return DriftPage(
      heading: 'Settings',
      children: [
        _Section('Appearance', [
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mode, label) in const [
                (ThemeMode.system, 'Same as phone'),
                (ThemeMode.light, 'Light'),
                (ThemeMode.dark, 'Dark'),
              ])
                _Choice(
                  label,
                  chosen: store.themeMode == mode,
                  onTap: () => store.themeMode = mode,
                ),
            ],
          ),
        ]),
        _Section('Shared links', [
          _Body(
            shared.isEmpty
                ? 'No entry is shared right now. Share one from its 3-dot menu.'
                : 'Turn a link off here at any time, and on again later. To '
                      'change what a link shows, open the entry’s Share sheet.',
          ),
          for (final s in shared) _SharedRow(entry: s.entry, link: s.link),
        ]),
        _Section('Import from Reflection', [
          const _Body(
            'Bring in entries and photos that Reflection exported. That needs '
            'its export folder, so it’s done in Settings on the web.',
          ),
          _Buttons([PillButton.card('Open on the web', onTap: onWeb)]),
        ]),
        _Section('Export', [
          _Body(
            'A zip of all ${plural(count, 'entry', 'entries')} as Markdown '
            'files, your photos, and one JSON file with everything.',
          ),
          _Buttons([
            PillButton.card(
              _exporting ? 'Preparing the zip…' : 'Download everything',
              onTap: _exporting ? null : _export,
            ),
          ]),
        ]),
        _Section('Backups', [
          const _Body(
            'Every night at 2:00 a copy of the journal goes to Neon object '
            'storage. The last 30 nights and one copy for each of the last 12 '
            'months are kept.',
          ),
          const SizedBox(height: 6),
          Text(_backups, style: note),
        ]),
        _Section('Restore test', [
          const _Body(
            'On the 1st of each month the newest nightly copy is loaded into a '
            'scratch area and every table is counted, so you know the copies '
            'can be brought back.',
          ),
          const SizedBox(height: 6),
          if (info?.restoreTest case final test?)
            _RestoreResult(test)
          else
            Text(
              info == null
                  ? _problem ?? 'Loading…'
                  : 'No restore test has run yet.',
              style: note,
            ),
          _Buttons([
            PillButton.card(
              _testing ? 'Testing…' : 'Run it now',
              onTap: _testing ? null : _testRestore,
            ),
          ]),
        ]),
        _Section('Access log', [
          const _Body(
            'Sign-ins, AI apps and API tokens that read or changed the journal. '
            'Kept for 90 days.',
          ),
          const SizedBox(height: 4),
          if (info == null || info.access.isEmpty)
            Text(
              info == null ? _problem ?? 'Loading…' : 'Nothing yet.',
              style: note,
            )
          else
            for (final a in info.access) _AccessRow(a),
        ]),
      ],
    );
  }
}

class _RestoreResult extends StatelessWidget {
  const _RestoreResult(this.test);

  final RestoreTest test;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final copy = test.copyAt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${test.ok ? 'Passed' : 'Failed'} · ${stamp(test.at)}',
            style: context.sans(14, color: test.ok ? c.ink : c.danger),
          ),
          if (test.ok)
            Text(
              '${test.restored} of ${test.inCopy} entries restored from the '
              'copy made ${copy == null ? 'earlier' : stamp(copy)}. '
              '${test.live} in the journal now.',
              style: context.sans(13, color: c.muted),
            ),
          if (test.error case final error?)
            Text(error, style: context.sans(13, color: c.danger)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CapLabel(title, size: 12),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.sans(14, line: 20, color: context.colors.muted),
  );
}

class _Buttons extends StatelessWidget {
  const _Buttons(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Wrap(spacing: 8, runSpacing: 8, children: children),
  );
}

class _Choice extends StatelessWidget {
  const _Choice(this.label, {required this.chosen, required this.onTap});

  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      selected: chosen,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: chosen ? c.ink : c.card,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: chosen ? c.ink : c.field),
        ),
        child: Text(
          label,
          style: context.sans(
            14,
            color: chosen ? c.paper : c.ink,
            weight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SharedRow extends StatelessWidget {
  const _SharedRow({required this.entry, required this.link});

  final Entry entry;
  final ShareLink link;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = link;
    final until = l.expiresAt;
    return RuledRow(
      vertical: 12,
      child: Row(
        children: [
          Expanded(
            child: Press.row(
              onTap: () => context.push(Routes.entry(entry.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    entry.title ?? longDay(entry.day),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.sans(15),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      text: l.on ? 'On' : 'Off',
                      style: TextStyle(
                        color: l.on ? c.ink : c.muted,
                        fontWeight: FontWeight.w500,
                      ),
                      children: [
                        TextSpan(
                          style: TextStyle(
                            color: c.faint,
                            fontWeight: FontWeight.w400,
                          ),
                          text: [
                            '',
                            if (l.label.isNotEmpty) 'For ${l.label}',
                            until == null
                                ? 'no end date'
                                : 'until ${weekdayName(until)}, ${until.day} '
                                      '${monthName(until)}',
                            switch (l.views) {
                              0 => 'not opened yet',
                              1 => 'opened once',
                              final n => 'opened $n times',
                            },
                          ].join(' · '),
                        ),
                      ],
                    ),
                    style: context.sans(12, line: 18),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          PillButton.card(
            l.on ? 'Turn off' : 'Turn on',
            onTap: () =>
                context.journal.updateShare(entry.id, l.copyWith(on: !l.on)),
          ),
        ],
      ),
    );
  }
}

class _AccessRow extends StatelessWidget {
  const _AccessRow(this.event);

  final AccessEvent event;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return RuledRow(
      vertical: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: event.kind,
                    children: [
                      if (event.client != null)
                        TextSpan(
                          text: ' · ${event.client}',
                          style: TextStyle(color: c.muted),
                        ),
                    ],
                  ),
                  style: context.sans(14),
                ),
              ),
              const SizedBox(width: 12),
              Text(stamp(event.at), style: context.sans(12, color: c.faint)),
            ],
          ),
          if (event.detail != null)
            Text(event.detail!, style: context.sans(12, color: c.faint)),
        ],
      ),
    );
  }
}
