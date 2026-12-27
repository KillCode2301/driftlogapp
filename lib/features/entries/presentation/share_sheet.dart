import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// The links to one entry, and a form for a new one.
Future<void> showShareSheet(BuildContext context, String entryId) =>
    showDriftSheet<void>(context, (_) => _ShareSheet(entryId));

/// How long a new link works. Null is until it's turned off.
const _lengths = <(int?, String)>[
  (1, '1 day'),
  (7, '1 week'),
  (30, '30 days'),
  (null, 'No end'),
];

/// What can come along with the text.
enum _Part {
  photos,
  mood,
  tags,
  people;

  bool isIn(ShareLink l) => switch (this) {
    photos => l.photos,
    mood => l.mood,
    tags => l.tags,
    people => l.people,
  };

  ShareLink set(ShareLink l, {required bool on}) => switch (this) {
    photos => l.copyWith(photos: on),
    mood => l.copyWith(mood: on),
    tags => l.copyWith(tags: on),
    people => l.copyWith(people: on),
  };
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet(this.entryId);

  final String entryId;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final _label = TextEditingController();
  int? _days = 7;
  Set<_Part> _include = {_Part.photos};
  String? _fresh;
  bool _making = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _make(Map<_Part, String> offered) async {
    if (_making) return;
    final store = context.journal;
    bool has(_Part p) => offered.containsKey(p) && _include.contains(p);
    FocusScope.of(context).unfocus();
    setState(() => _making = true);
    await attempt(context, () async {
      _fresh = await store.addShare(
        widget.entryId,
        label: _label.text.trim(),
        days: _days,
        photos: has(_Part.photos),
        mood: has(_Part.mood),
        tags: has(_Part.tags),
        people: has(_Part.people),
      );
      if (mounted) _label.clear();
    });
    if (mounted) setState(() => _making = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final entry = store.entry(widget.entryId);
    if (entry == null) return const SizedBox.shrink();
    final links = entry.shares;
    final people = store.peopleIn(entry).length;
    final photos = entry.photos.length;
    final offered = {
      if (photos > 0)
        _Part.photos: photos == 1 ? 'The photo' : 'The $photos photos',
      if (entry.mood != null) _Part.mood: 'Mood',
      if (entry.tags.length > people) _Part.tags: 'Tags',
      if (people > 0) _Part.people: 'People’s names',
    };
    final label = context.sans(13, color: c.muted);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Share this entry',
              style: context.serif(20, weight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              'Anyone with the link can read it, without an account. They can’t '
              'see anything else in your journal.',
              style: context.sans(13, line: 20, color: c.muted),
            ),
            if (links.isNotEmpty) ...[
              const SizedBox(height: 20),
              CapLabel(
                links.length == 1 ? 'Your link' : 'Your ${links.length} links',
                ruled: true,
              ),
              for (final l in links)
                _LinkRow(
                  key: ValueKey(l.id),
                  entryId: entry.id,
                  link: l,
                  fresh: l.id == _fresh,
                  offered: offered,
                ),
            ],
            const SizedBox(height: 24),
            CapLabel(links.isEmpty ? 'New link' : 'Another link', ruled: true),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                text: 'Who’s it for? ',
                children: [
                  TextSpan(
                    text: 'Only you see this.',
                    style: TextStyle(color: c.faint),
                  ),
                ],
              ),
              style: label,
            ),
            const SizedBox(height: 6),
            DriftField(
              controller: _label,
              label: 'Who’s it for?',
              hint: 'Maya',
              maxLength: 80,
              fill: c.paper,
            ),
            const SizedBox(height: 16),
            Text('Link works for', style: label),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (days, name) in _lengths)
                  Press(
                    selected: _days == days,
                    onTap: () => setState(() => _days = days),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _days == days ? c.ink : c.tag,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        name,
                        style: context.sans(
                          13,
                          color: _days == days ? c.paper : c.ink2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (offered.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Include', style: label),
              _Toggles(
                offered,
                isOn: _include.contains,
                onChanged: (p, on) => setState(
                  () => _include = on
                      ? {..._include, p}
                      : _include.difference({p}),
                ),
              ),
            ],
            const SizedBox(height: 20),
            PillButton.filled(
              _making ? 'Making link…' : 'Make link',
              icon: DriftIcons.link,
              height: 48,
              onTap: _making ? null : () => _make(offered),
            ),
            const SizedBox(height: 12),
            Text(
              'The page shows the entry as it is now, so later edits and '
              'changes to a link show up there too. Moving the entry to the '
              'Trash switches its links off.',
              style: context.sans(12, line: 18, color: c.faint),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggles extends StatelessWidget {
  const _Toggles(this.offered, {required this.isOn, required this.onChanged});

  final Map<_Part, String> offered;
  final bool Function(_Part p) isOn;
  final void Function(_Part p, bool on) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, MapEntry(key: part, value: name))
            in offered.entries.indexed)
          RuledRow(
            vertical: 1,
            last: i == offered.length - 1,
            child: Row(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(name, style: context.sans(15)),
                  ),
                ),
                DriftSwitch(
                  label: name,
                  value: isOn(part),
                  onChanged: (on) => onChanged(part, on),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One link: its switch, Copy and Send, what it shows, and Delete.
class _LinkRow extends StatefulWidget {
  const _LinkRow({
    super.key,
    required this.entryId,
    required this.link,
    required this.fresh,
    required this.offered,
  });

  final String entryId;
  final ShareLink link;
  final bool fresh;
  final Map<_Part, String> offered;

  @override
  State<_LinkRow> createState() => _LinkRowState();
}

class _LinkRowState extends State<_LinkRow> {
  bool _editing = false;
  bool _deleting = false;
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link.url));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => _copied = false);
  }

  void _update(ShareLink link) =>
      context.journal.updateShare(widget.entryId, link);

  String get _details {
    final l = widget.link;
    final until = l.expiresAt;
    final with_ = [
      for (final p in _Part.values)
        if (p.isIn(l)) p.name,
    ];
    return [
      if (!l.on)
        'Off: nobody can open it'
      else if (until == null)
        'No end date'
      else
        'Until ${cardDay(until)}, ${clockTime(until)}',
      with_.isEmpty ? 'Text only' : 'With ${with_.join(', ')}',
      switch (l.views) {
        0 => 'Not opened yet',
        1 => 'Opened once',
        final n => 'Opened $n times',
      },
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = widget.link;
    const small = EdgeInsets.symmetric(horizontal: 8, vertical: 10);
    return RuledRow(
      vertical: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            l.label.isEmpty ? 'Link' : l.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.sans(
                              15,
                              color: l.on ? c.ink : c.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: l.on ? c.ink : c.tag,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            l.on ? 'On' : 'Off',
                            style: context.sans(
                              11,
                              color: l.on ? c.paper : c.faint,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _details,
                      style: context.sans(12, line: 18, color: c.faint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              DriftSwitch(
                label: 'This link works',
                value: l.on,
                onChanged: (on) => _update(l.copyWith(on: on)),
              ),
            ],
          ),
          if (widget.fresh && l.on)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.paper,
                border: Border.all(color: c.chip),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(l.url, style: context.sans(12, color: c.ink2)),
            ),
          const SizedBox(height: 6),
          if (_deleting)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Delete this link?',
                    style: context.sans(13, color: c.muted),
                  ),
                ),
                TextAction(
                  'Delete',
                  color: c.danger,
                  weight: FontWeight.w500,
                  padding: small,
                  onTap: () =>
                      context.journal.deleteShare(widget.entryId, l.id),
                ),
                TextAction(
                  'Keep',
                  padding: small,
                  onTap: () => setState(() => _deleting = false),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (l.on) ...[
                        PillButton.soft(
                          _copied ? 'Copied' : 'Copy',
                          onTap: _copy,
                        ),
                        PillButton.soft(
                          'Send',
                          onTap: () => SharePlus.instance.share(
                            ShareParams(uri: Uri.parse(l.url)),
                          ),
                        ),
                      ],
                      if (widget.offered.isNotEmpty)
                        TextAction(
                          _editing ? 'Done' : 'What it shows',
                          color: c.ink2,
                          padding: small,
                          onTap: () => setState(() => _editing = !_editing),
                        ),
                    ],
                  ),
                ),
                TextAction(
                  'Delete',
                  padding: const EdgeInsets.fromLTRB(8, 10, 0, 10),
                  onTap: () => setState(() => _deleting = true),
                ),
              ],
            ),
          if (_editing)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.paper,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _Toggles(
                widget.offered,
                isOn: (p) => p.isIn(l),
                onChanged: (p, on) => _update(p.set(l, on: on)),
              ),
            ),
        ],
      ),
    );
  }
}
