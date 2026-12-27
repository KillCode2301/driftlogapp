/// Text with a selection, free of any Flutter type.
typedef Draft = ({String text, int start, int end});

/// The kinds of line the format bar makes.
enum LineKind {
  heading('## '),
  bullet('- '),
  number('1. '),
  quote('> ');

  const LineKind(this.prefix);

  final String prefix;
}

/// The marks round the cursor, for lighting up the format bar.
typedef Format = ({bool bold, bool italic, LineKind? line});

final _linePrefix = RegExp(r'^(#{1,6} |[-*+] |\d+[.)] |> )');

LineKind? _kindOf(String line) {
  final prefix = _linePrefix.stringMatch(line);
  return switch (prefix?[0]) {
    null => null,
    '#' => LineKind.heading,
    '>' => LineKind.quote,
    '-' || '*' || '+' => LineKind.bullet,
    _ => LineKind.number,
  };
}

int _lineStart(String text, int at) =>
    at == 0 ? 0 : text.lastIndexOf('\n', at - 1) + 1;

int _lineEnd(String text, int at) {
  final end = text.indexOf('\n', at);
  return end < 0 ? text.length : end;
}

/// Finds the pair of [mark]s on this line that the selection sits inside.
({int open, int close})? _pairAround(Draft d, String mark) {
  final from = _lineStart(d.text, d.start);
  final line = d.text.substring(from, _lineEnd(d.text, d.start));
  final pattern = mark == '**'
      ? RegExp(r'\*\*(.*?)\*\*')
      : RegExp(r'(?<!\*)\*(?!\*)(.*?)(?<!\*)\*(?!\*)');
  for (final m in pattern.allMatches(line)) {
    final open = from + m.start;
    final close = from + m.end - mark.length;
    if (d.start >= open + mark.length && d.end <= close) {
      return (open: open, close: close);
    }
  }
  return null;
}

Format formatAt(Draft d) => (
  bold: _pairAround(d, '**') != null,
  italic: _pairAround(d, '*') != null,
  line: _kindOf(
    d.text.substring(_lineStart(d.text, d.start), _lineEnd(d.text, d.start)),
  ),
);

/// Puts [mark]s round the selection, or takes them off when it's already
/// inside a pair. With nothing selected the cursor lands between them.
Draft toggleMark(Draft d, String mark) {
  final n = mark.length;
  final pair = _pairAround(d, mark);
  if (pair != null) {
    return (
      text: d.text
          .replaceRange(pair.close, pair.close + n, '')
          .replaceRange(pair.open, pair.open + n, ''),
      start: d.start - n,
      end: d.end - n,
    );
  }
  final inside = d.text.substring(d.start, d.end);
  return (
    text: d.text.replaceRange(d.start, d.end, '$mark$inside$mark'),
    start: d.start + n,
    end: d.end + n,
  );
}

/// Turns the selected lines into [kind], or back into plain text when they
/// already are.
Draft toggleLines(Draft d, LineKind kind) {
  final from = _lineStart(d.text, d.start);
  final to = _lineEnd(d.text, d.end);
  final lines = d.text.substring(from, to).split('\n');
  final off = lines.every((l) => _kindOf(l) == kind);
  var n = 1;
  var firstShift = 0;
  final out = <String>[];
  for (final (i, line) in lines.indexed) {
    final bare = line.replaceFirst(_linePrefix, '');
    final prefix = off
        ? ''
        : kind == LineKind.number
        ? '${n++}. '
        : kind.prefix;
    out.add('$prefix$bare');
    if (i == 0) firstShift = out.first.length - line.length;
  }
  final text = d.text.replaceRange(from, to, out.join('\n'));
  final shift = text.length - d.text.length;
  final start = (d.start + firstShift).clamp(from, text.length);
  return (
    text: text,
    start: start,
    end: (d.end + shift).clamp(start, text.length),
  );
}

/// Makes the selection a link, or drops in the address when nothing is
/// selected.
Draft addLink(Draft d, String address) {
  final href =
      RegExp('^[a-z][a-z0-9+.-]*:', caseSensitive: false).hasMatch(address)
      ? address
      : 'https://$address';
  final label = d.start == d.end ? address : d.text.substring(d.start, d.end);
  final link = '[$label]($href)';
  final end = d.start + link.length;
  return (
    text: d.text.replaceRange(d.start, d.end, link),
    start: end,
    end: end,
  );
}

/// Puts a paragraph of its own after the cursor's line, such as a photo.
Draft insertBlock(Draft d, String block) {
  final at = _lineEnd(d.text, d.end);
  final before = d.text.substring(0, at).trimRight();
  final after = d.text.substring(at).trimLeft();
  final head = before.isEmpty ? '$block\n\n' : '$before\n\n$block\n\n';
  return (text: '$head$after', start: head.length, end: head.length);
}

/// Called right after Enter: carries a list or quote on to the new line, or
/// ends it when the line before was left empty. Null when there's nothing to
/// carry on.
Draft? continueList(Draft d) {
  final at = d.start;
  if (d.end != at || at == 0 || d.text[at - 1] != '\n') return null;
  final from = _lineStart(d.text, at - 1);
  final line = d.text.substring(from, at - 1);
  final kind = _kindOf(line);
  if (kind == null || kind == LineKind.heading) return null;
  final prefix = _linePrefix.stringMatch(line)!;
  if (line.length == prefix.length) {
    return (text: d.text.replaceRange(from, at, ''), start: from, end: from);
  }
  final next = kind == LineKind.number
      ? '${int.parse(RegExp(r'\d+').stringMatch(prefix)!) + 1}. '
      : prefix;
  return (
    text: d.text.replaceRange(at, at, next),
    start: at + next.length,
    end: at + next.length,
  );
}
