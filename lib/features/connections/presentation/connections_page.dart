import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// AI apps and scripts that can reach the journal.
class ConnectionsPage extends StatelessWidget {
  const ConnectionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    final small = context.sans(13, line: 20, color: c.faint);

    Future<void> ask(String question, String action, VoidCallback onYes) async {
      if (await confirm(context, question, action: action, danger: true)) {
        onYes();
      }
    }

    return DriftPage(
      heading: 'MCP connections',
      subheading: 'AI apps you connect here can read and write your journal.',
      children: [
        const SizedBox(height: 32),
        const CapLabel('Server address', size: 12),
        const SizedBox(height: 8),
        _CopyField(store.mcpUrl),
        const SizedBox(height: 8),
        Text(
          'In Claude, add it under Settings, Connectors, Add custom connector. '
          'You’ll be asked to sign in here and approve.',
          style: small,
        ),
        const SizedBox(height: 32),
        const CapLabel('Connected apps', size: 12),
        if (store.apps.isEmpty)
          const EmptyState(
            compact: true,
            icon: DriftIcons.plug,
            title: 'No apps connected yet',
            hint: 'Add the server address above to Claude, and it will show up here.',
          ),
        for (final a in store.apps)
          _Row(
            title: a.name,
            detail: 'Read and write · last used ${stamp(a.lastUsedAt)}',
            action: 'Disconnect',
            onAction: () => ask(
              'Disconnect ${a.name}? Its next request will be refused until you '
                  'connect it again.',
              'Disconnect',
              () => store.disconnectApp(a.id),
            ),
          ),
        const SizedBox(height: 32),
        const CapLabel('Personal API tokens', size: 12),
        const SizedBox(height: 4),
        Text(
          'For your own scripts: send one as “Authorization: Bearer dl_…” to '
          '${store.origin}/api/v1/entries.',
          style: small,
        ),
        for (final t in store.tokens)
          _Row(
            title: t.name,
            detail:
                '${t.prefix}… · ${t.lastUsedAt == null ? 'made ${stamp(t.createdAt)}, not used yet' : 'last used ${stamp(t.lastUsedAt!)}'}',
            action: 'Revoke',
            onAction: () => ask(
              'Revoke “${t.name}”? Scripts using it stop working.',
              'Revoke',
              () => store.revokeToken(t.id),
            ),
          ),
        // Keyed, so the rows above can change without it losing the new token.
        const _NewToken(key: ValueKey('new token')),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.detail,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String detail;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return RuledRow(
      vertical: 12,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.sans(15)),
                Text(detail, style: context.sans(12, color: c.faint)),
              ],
            ),
          ),
          TextAction(
            action,
            color: c.danger,
            padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
            onTap: onAction,
          ),
        ],
      ),
    );
  }
}

class _CopyField extends StatefulWidget {
  const _CopyField(this.value);

  final String value;

  @override
  State<_CopyField> createState() => _CopyFieldState();
}

class _CopyFieldState extends State<_CopyField> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.field),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.sans(13),
            ),
          ),
          TextAction(
            _copied ? 'Copied' : 'Copy',
            color: c.ink,
            weight: FontWeight.w500,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: _copy,
          ),
        ],
      ),
    );
  }
}

class _NewToken extends StatefulWidget {
  const _NewToken({super.key});

  @override
  State<_NewToken> createState() => _NewTokenState();
}

class _NewTokenState extends State<_NewToken> {
  final _name = TextEditingController();
  String? _made;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    if (_busy) return;
    final store = context.journal;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    await attempt(context, () async {
      _made = await store.addToken(_name.text);
      if (mounted) _name.clear();
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_made case final token?)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Copy this token now. It won’t be shown again.',
                  style: context.sans(13),
                ),
                const SizedBox(height: 8),
                _CopyField(token),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DriftField(
                controller: _name,
                label: 'Token name',
                hint: 'Token name, like Shortcuts',
                maxLength: 60,
                action: TextInputAction.done,
                onSubmitted: (_) => _make(),
              ),
            ),
            const SizedBox(width: 8),
            PillButton.outlined(
              'New token',
              height: 46,
              onTap: _busy ? null : _make,
            ),
          ],
        ),
      ],
    );
  }
}
