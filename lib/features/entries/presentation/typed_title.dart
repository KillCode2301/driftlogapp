import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:material_ui/material_ui.dart';

const _start = 140;

int _step(int letters) =>
    (1100 / (letters == 0 ? 1 : letters)).clamp(16, 42).round();

/// When the title has finished typing, so the rest can follow.
Duration typingEnds(String? title) {
  if (title == null) return Duration.zero;
  final n = title.characters.length;
  return Duration(milliseconds: _start + n * _step(n));
}

/// A title that types itself out, letter by letter, with a caret that blinks
/// a little at the end. Screen readers get the plain title.
class TypedTitle extends StatefulWidget {
  const TypedTitle(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<TypedTitle> createState() => _TypedTitleState();
}

class _TypedTitleState extends State<TypedTitle>
    with SingleTickerProviderStateMixin {
  static const _blink = 1300;
  late final int _typed = typingEnds(widget.text).inMilliseconds;
  late final _at = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _typed + _blink),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _at.value = 1;
    } else if (!_at.isAnimating && !_at.isCompleted) {
      _at.forward();
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final letters = widget.text.characters.toList();
    final step = _step(letters.length);
    final ink = widget.style.color!;
    return Semantics(
      header: true,
      label: widget.text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _at,
        builder: (context, _) {
          if (_at.isCompleted) return Text(widget.text, style: widget.style);
          final ms = _at.value * (_typed + _blink);
          final typed = ((ms - _start) / step).clamp(0, letters.length).toInt();
          final span = TextSpan(
            style: widget.style,
            children: [
              // Every letter is laid out from the start, so nothing moves.
              for (final (i, letter) in letters.indexed)
                TextSpan(
                  text: letter,
                  style: TextStyle(
                    color: ink.withValues(
                      alpha: ((ms - _start - i * step) / 180).clamp(0, 1),
                    ),
                  ),
                ),
            ],
          );
          final since = (ms - _typed) / _blink;
          final caretOn =
              ms > _start && (since < 0.3 || (since > 0.55 && since < 0.85));
          return CustomPaint(
            foregroundPainter: _Caret(
              span,
              letters.take(typed).join().length,
              caretOn ? ink : null,
              MediaQuery.textScalerOf(context),
            ),
            child: Text.rich(span),
          );
        },
      ),
    );
  }
}

class _Caret extends CustomPainter {
  const _Caret(this.span, this.offset, this.color, this.scaler);

  final TextSpan span;
  final int offset;
  final Color? color;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (color == null) return;
    final text = TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: size.width);
    final at = text.getOffsetForCaret(TextPosition(offset: offset), Rect.zero);
    final line = text.preferredLineHeight;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(at.dx + 2, at.dy + line * 0.16, 2, line * 0.68),
        const Radius.circular(1),
      ),
      Paint()..color = color!,
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_Caret oldDelegate) =>
      oldDelegate.offset != offset || oldDelegate.color != color;
}
