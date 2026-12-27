import 'package:driftlogapp/core/format/days.dart';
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

/// Appearance, shared links, and getting the journal in and out. Import,
/// export and the restore test need the backend, so their buttons say so.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
    void later() => showNotConnected(context);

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
            'Choose the JSON (or CSV) file Reflection exports. You’ll see what’s '
            'in it before anything is added.',
          ),
          _Buttons([
            PillButton.card('Choose Reflection export…', onTap: later),
          ]),
        ]),
        _Section('Photos from Reflection', [
          const _Body(
            'Choose the folder Reflection exported, with entries.json and the '
            'images folder in it. Each photo goes on the entry it came from, '
            'once that entry is in Driftlog.',
          ),
          _Buttons([
            PillButton.card('Choose export folder…', onTap: later),
            PillButton.card('Choose files…', onTap: later),
          ]),
        ]),
        _Section('Export', [
          _Body(
            'A zip of all ${plural(count, 'entry', 'entries')} as Markdown '
            'files, your photos, and one JSON file with everything.',
          ),
          _Buttons([PillButton.card('Download everything', onTap: later)]),
        ]),
        _Section('Backups', [
          const _Body(
            'Every night at 2:00 a copy of the journal goes to Neon object '
            'storage. The last 30 nights and one copy for each of the last 12 '
            'months are kept.',
          ),
          const SizedBox(height: 6),
          Text('Backups show here once the app is connected.', style: note),
        ]),
        _Section('Restore test', [
          const _Body(
            'On the 1st of each month the newest nightly copy is loaded into a '
            'scratch area and every table is counted, so you know the copies '
            'can be brought back.',
          ),
          const SizedBox(height: 6),
          Text('No restore test has run yet.', style: note),
          _Buttons([PillButton.card('Run it now', onTap: later)]),
        ]),
        _Section('Access log', [
          const _Body(
            'Sign-ins, AI apps and API tokens that read or changed the journal. '
            'Kept for 90 days.',
          ),
          const SizedBox(height: 4),
          for (final a in store.accessLog) _AccessRow(a),
        ]),
      ],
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
