import 'package:material_ui/material_ui.dart';

/// Anything you tap. It shrinks or fades a little under the finger instead of
/// rippling, and reads as a button to screen readers.
class Press extends StatefulWidget {
  const Press({
    super.key,
    required this.onTap,
    required this.child,
    this.scale = 0.97,
    this.pressedOpacity = 1,
    this.label,
    this.selected,
  });

  /// For list rows: they fade and keep their size.
  const Press.row({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
  }) : scale = 1,
       pressedOpacity = 0.6;

  /// Null disables the button.
  final VoidCallback? onTap;
  final Widget child;
  final double scale;
  final double pressedOpacity;

  /// Read out in place of the child's own text.
  final String? label;
  final bool? selected;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      container: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label == null ? null : widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 140),
          child: AnimatedOpacity(
            opacity: _down ? widget.pressedOpacity : 1,
            duration: const Duration(milliseconds: 140),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
