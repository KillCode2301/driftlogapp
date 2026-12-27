import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:material_ui/material_ui.dart';

/// A 44-point icon button.
class IconAction extends StatelessWidget {
  const IconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 22,
    this.color,
  });

  final DriftIcons icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.ink;
    return Press(
      onTap: onTap,
      label: label,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: DriftIcon(
            icon,
            size: size,
            color: onTap == null ? color.withValues(alpha: 0.35) : color,
          ),
        ),
      ),
    );
  }
}

enum _PillStyle { filled, outlined, card, soft }

/// The rounded buttons, from the full-width primary to small chips.
class PillButton extends StatelessWidget {
  /// Ink on paper, for the main action.
  const PillButton.filled(
    this.text, {
    super.key,
    required this.onTap,
    this.height = 52,
    this.fontSize = 15,
    this.icon,
  }) : _style = _PillStyle.filled;

  const PillButton.outlined(
    this.text, {
    super.key,
    required this.onTap,
    this.height = 44,
    this.fontSize = 14,
    this.icon,
  }) : _style = _PillStyle.outlined;

  /// The smaller outlined buttons in Settings.
  const PillButton.card(
    this.text, {
    super.key,
    required this.onTap,
    this.height = 38,
    this.fontSize = 14,
    this.icon,
  }) : _style = _PillStyle.card;

  const PillButton.soft(
    this.text, {
    super.key,
    required this.onTap,
    this.height = 36,
    this.fontSize = 13,
    this.icon,
  }) : _style = _PillStyle.soft;

  final String text;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;
  final DriftIcons? icon;
  final _PillStyle _style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, ink, border) = switch (_style) {
      _PillStyle.filled => (c.ink, c.paper, null),
      _PillStyle.outlined => (null, c.ink, c.field),
      _PillStyle.card => (c.card, c.ink, c.field),
      _PillStyle.soft => (c.tag, c.ink, null),
    };
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Press(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.symmetric(horizontal: height * 0.42),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(height),
            border: border == null ? null : Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                DriftIcon(icon!, size: 18, color: ink),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: context.sans(
                    fontSize,
                    color: ink,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A plain word you can tap, with a comfortable target around it.
class TextAction extends StatelessWidget {
  const TextAction(
    this.text, {
    super.key,
    required this.onTap,
    this.color,
    this.size = 13,
    this.weight = FontWeight.w400,
    this.underline = false,
    this.padding = const EdgeInsets.symmetric(vertical: 10),
  });

  final String text;
  final VoidCallback? onTap;
  final Color? color;
  final double size;
  final FontWeight weight;
  final bool underline;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Container(
          decoration: underline
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.chip)),
                )
              : null,
          child: Text(
            text,
            style: context.sans(size, color: color ?? c.muted, weight: weight),
          ),
        ),
      ),
    );
  }
}

/// A tag you can tap.
class TagChip extends StatelessWidget {
  const TagChip(
    this.text, {
    super.key,
    required this.onTap,
    this.background,
    this.color,
  });

  final String text;
  final VoidCallback onTap;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: background ?? c.tag,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(text, style: context.sans(13, color: color ?? c.ink2)),
      ),
    );
  }
}

/// The app's text field: a 48-point rounded box that darkens when focused.
class DriftField extends StatefulWidget {
  const DriftField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.label,
    this.autofocus = false,
    this.obscure = false,
    this.serif = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.action,
    this.autofill,
    this.fill,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;

  /// For screen readers, when no visible label sits next to the field.
  final String? label;

  /// Takes the focus when the field appears, even from another field, and
  /// scrolls into view. Flutter's own autofocus gives way to the other field.
  final bool autofocus;
  final bool obscure;
  final bool serif;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? action;
  final Iterable<String>? autofill;
  final Color? fill;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<DriftField> createState() => _DriftFieldState();
}

class _DriftFieldState extends State<DriftField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    if (!widget.autofocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    final style = widget.serif
        ? context.serif(16, line: 24)
        : context.sans(16, line: 24);
    return Semantics(
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscure,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        keyboardType: widget.keyboardType,
        textInputAction: widget.action,
        autofillHints: widget.autofill,
        textCapitalization: widget.serif
            ? TextCapitalization.sentences
            : TextCapitalization.none,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: style,
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          hintText: widget.hint,
          hintStyle: style.copyWith(color: c.faint),
          filled: true,
          fillColor: widget.fill ?? c.card,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          enabledBorder: border(c.field),
          focusedBorder: border(c.ink),
        ),
      ),
    );
  }
}

/// A box that opens a menu of choices, like the web's select fields.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '$label: ${options[value]}',
      excludeSemantics: true,
      child: Theme(
        // The menu shows its own pressed state; the box shouldn't tint.
        data: Theme.of(context).copyWith(hoverColor: Colors.transparent),
        child: PopupMenuButton<int>(
          tooltip: '',
          position: PopupMenuPosition.under,
          constraints: const BoxConstraints(minWidth: 160, maxHeight: 340),
          onSelected: (i) => onChanged(options.keys.elementAt(i)),
          itemBuilder: (context) => [
            for (final (i, o) in options.entries.indexed)
              PopupMenuItem(
                value: i,
                height: 44,
                child: Text(
                  o.value,
                  style: context.sans(
                    15,
                    weight: o.key == value ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
          ],
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.field),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    options[value] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.sans(16, line: 22),
                  ),
                ),
                RotatedBox(
                  quarterTurns: 1,
                  child: DriftIcon(
                    DriftIcons.forward,
                    size: 14,
                    color: c.faint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The black and white on/off switch.
class DriftSwitch extends StatelessWidget {
  const DriftSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 44,
            height: 26,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? c.ink : c.chip,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(color: c.paper, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}
