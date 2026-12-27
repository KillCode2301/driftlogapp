import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:material_ui/material_ui.dart';

/// A line with a small arrow that opens what's under it. The builder gets a
/// callback that closes it again.
class Disclosure extends StatefulWidget {
  const Disclosure({super.key, required this.label, required this.builder});

  final String label;
  final Widget Function(BuildContext context, VoidCallback close) builder;

  @override
  State<Disclosure> createState() => _DisclosureState();
}

class _DisclosureState extends State<Disclosure> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Press(
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: DriftIcon(
                      DriftIcons.forward,
                      size: 14,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(widget.label, style: context.sans(13, color: c.muted)),
                ],
              ),
            ),
          ),
        ),
        if (_open) Rise(child: widget.builder(context, _toggle)),
      ],
    );
  }
}
