import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/features/entries/domain/markdown_editing.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Holds an entry's Markdown and shows it styled while it's being written:
/// bold looks bold, headings look like headings, and the marks themselves
/// turn faint.
class MarkdownController extends TextEditingController {
  MarkdownController({super.text});

  Draft get draft {
    final s = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    return (text: text, start: s.start, end: s.end);
  }

  set draft(Draft d) => value = TextEditingValue(
    text: d.text,
    selection: TextSelection(baseOffset: d.start, extentOffset: d.end),
  );

  static final _inline = RegExp(
    r'(?<photo>!\[[^\]]*\]\(photo:[^)]*\))'
    r'|(?<bold>\*\*.+?\*\*)'
    r'|(?<italic>(?<!\*)\*(?!\*).+?(?<!\*)\*(?!\*))'
    r'|(?<link>\[[^\]]+\]\([^)]*\))',
  );
  static final _prefix = RegExp(r'^(#{1,6} |[-*+] |\d+[.)] |> )');

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final faint = TextStyle(color: context.colors.faint);
    final spans = <TextSpan>[];
    for (final (i, line) in text.split('\n').indexed) {
      if (i > 0) spans.add(const TextSpan(text: '\n'));
      final prefix = _prefix.stringMatch(line) ?? '';
      final lineStyle = switch (prefix.isEmpty ? '' : prefix[0]) {
        '#' => context.serif(20, line: 30, weight: FontWeight.w500),
        '>' => TextStyle(color: context.colors.muted),
        _ => null,
      };
      spans.add(
        TextSpan(
          style: lineStyle,
          children: [
            if (prefix.isNotEmpty) TextSpan(text: prefix, style: faint),
            ..._styled(context, line.substring(prefix.length), faint),
          ],
        ),
      );
    }
    return TextSpan(style: style, children: spans);
  }

  List<TextSpan> _styled(BuildContext context, String line, TextStyle faint) {
    final out = <TextSpan>[];
    var at = 0;
    for (final m in _inline.allMatches(line)) {
      if (m.start > at) out.add(TextSpan(text: line.substring(at, m.start)));
      final all = m[0]!;
      if (m.namedGroup('photo') != null) {
        out.add(TextSpan(text: all, style: faint));
      } else if (m.namedGroup('link') != null) {
        final close = all.indexOf('](');
        out
          ..add(TextSpan(text: '[', style: faint))
          ..add(
            TextSpan(
              text: all.substring(1, close),
              style: const TextStyle(decoration: TextDecoration.underline),
            ),
          )
          ..add(TextSpan(text: all.substring(close), style: faint));
      } else {
        final bold = m.namedGroup('bold') != null;
        final mark = bold ? '**' : '*';
        out
          ..add(TextSpan(text: mark, style: faint))
          ..add(
            TextSpan(
              text: all.substring(mark.length, all.length - mark.length),
              style: bold
                  ? TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.colors.ink,
                    )
                  : const TextStyle(fontStyle: FontStyle.italic),
            ),
          )
          ..add(TextSpan(text: mark, style: faint));
      }
      at = m.end;
    }
    if (at < line.length) out.add(TextSpan(text: line.substring(at)));
    return out;
  }
}

/// Carries lists and quotes on to the next line when Enter is pressed.
class ListContinuation extends TextInputFormatter {
  const ListContinuation();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final typedOne = newValue.text.length == oldValue.text.length + 1;
    if (!typedOne || !newValue.selection.isValid) return newValue;
    final next = continueList((
      text: newValue.text,
      start: newValue.selection.start,
      end: newValue.selection.end,
    ));
    return next == null
        ? newValue
        : TextEditingValue(
            text: next.text,
            selection: TextSelection.collapsed(offset: next.start),
          );
  }
}
