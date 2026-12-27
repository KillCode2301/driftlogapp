import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/features/entries/domain/markdown_editing.dart';
import 'package:driftlogapp/features/entries/presentation/markdown_controller.dart';
import 'package:material_ui/material_ui.dart';

/// The formatting row above the text: bold, italic, heading, lists, quote and
/// link. Everything it makes is plain Markdown.
class FormatBar extends StatefulWidget {
  const FormatBar({super.key, required this.controller, required this.focus});

  final MarkdownController controller;
  final FocusNode focus;

  @override
  State<FormatBar> createState() => _FormatBarState();
}

class _FormatBarState extends State<FormatBar> {
  final _address = TextEditingController();
  Draft? _linking;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _apply(Draft Function(Draft d) change) {
    widget.controller.draft = change(widget.controller.draft);
    widget.focus.requestFocus();
  }

  void _startLink() => setState(() {
    // The text field forgets its selection while the address is typed.
    _linking = widget.controller.draft;
    _address.clear();
  });

  void _endLink({required bool add}) {
    final from = _linking!;
    final address = _address.text.trim();
    setState(() => _linking = null);
    _apply((_) => add && address.isNotEmpty ? addLink(from, address) : from);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_linking != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: DriftField(
                controller: _address,
                autofocus: true,
                label: 'Link address',
                hint: 'Paste a link',
                keyboardType: TextInputType.url,
                action: TextInputAction.done,
                onSubmitted: (_) => _endLink(add: true),
              ),
            ),
            const SizedBox(width: 8),
            PillButton.filled(
              'Add',
              height: 40,
              fontSize: 14,
              onTap: () => _endLink(add: true),
            ),
            TextAction(
              'Cancel',
              size: 14,
              padding: const EdgeInsets.all(12),
              onTap: () => _endLink(add: false),
            ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.focus]),
      builder: (context, _) {
        // Nothing is marked as on until there is a cursor in the text.
        final f = widget.focus.hasFocus
            ? formatAt(widget.controller.draft)
            : null;
        Widget button(
          DriftIcons icon,
          String label,
          VoidCallback onTap, {
          bool on = false,
        }) => Press(
          onTap: onTap,
          label: label,
          selected: on,
          child: Container(
            width: 42,
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: on ? c.ink : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: DriftIcon(icon, size: 20, color: on ? c.paper : c.ink2),
              ),
            ),
          ),
        );
        Widget line(DriftIcons icon, String label, LineKind kind) => button(
          icon,
          label,
          on: f?.line == kind,
          () => _apply((d) => toggleLines(d, kind)),
        );
        final rule = Container(
          width: 1,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          color: c.line,
        );

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              button(
                DriftIcons.bold,
                'Bold',
                on: f?.bold ?? false,
                () => _apply((d) => toggleMark(d, '**')),
              ),
              button(
                DriftIcons.italic,
                'Italic',
                on: f?.italic ?? false,
                () => _apply((d) => toggleMark(d, '*')),
              ),
              rule,
              line(DriftIcons.heading, 'Heading', LineKind.heading),
              line(DriftIcons.bullets, 'Bulleted list', LineKind.bullet),
              line(DriftIcons.numbers, 'Numbered list', LineKind.number),
              rule,
              line(DriftIcons.quote, 'Quote', LineKind.quote),
              button(DriftIcons.link, 'Link', _startLink),
            ],
          ),
        );
      },
    );
  }
}
