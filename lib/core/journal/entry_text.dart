// Pure helpers for entry text and the tags that change how an entry looks.

import 'package:driftlogapp/core/format/days.dart';

const letterTag = 'My Someone';
const deepTag = 'Deep Reflection';

String tagKey(String name) => name.trim().toLowerCase();

/// Letters to My Someone show as a sealed envelope.
bool isLetter(List<String> tags) =>
    tags.any((t) => tagKey(t) == tagKey(letterTag));

/// Deep reflections show as cream paper with a ribbon. A letter stays a letter.
bool isDeep(List<String> tags) =>
    !isLetter(tags) && tags.any((t) => tagKey(t) == tagKey(deepTag));

final _letterPrefix = RegExp(
  r'^\s*letter to my someone\b[\s,:;–—-]*',
  caseSensitive: false,
);

/// "October 2026" for "Letter to My Someone, October 2026", any other title as
/// it is, and the entry's month when it has none.
String letterHeading(String? title, DateTime day) {
  final rest = title?.replaceFirst(_letterPrefix, '').trim() ?? '';
  return rest.isEmpty ? monthLabel(day) : rest;
}

/// Splits a letter into its text and its sign-off: the closing paragraph that
/// opens with "Yours", or a short last paragraph such as a name alone.
({String body, String signOff}) splitSignOff(String text) {
  final paras = text.trimRight().split(RegExp(r'\n[ \t]*\n'));
  for (var i = paras.length - 1; i >= 1 && i >= paras.length - 3; i--) {
    if (RegExp(r'^\s*yours\b', caseSensitive: false).hasMatch(paras[i])) {
      return (
        body: paras.take(i).join('\n\n'),
        signOff: paras.skip(i).join('\n\n'),
      );
    }
  }
  final last = paras.last.trim();
  if (paras.length > 1 &&
      last.isNotEmpty &&
      last.length <= 40 &&
      !last.contains('](')) {
    return (body: paras.take(paras.length - 1).join('\n\n'), signOff: last);
  }
  return (body: text, signOff: '');
}

/// Photos placed in the text are written as `![caption](/api/photos/id)`.
final _inlinePhoto = RegExp(r'!\[[^\]]*\]\(/api/photos/([\w-]+)[^)]*\)');
final _photoSrc = RegExp(r'^/api/photos/([\w-]+)');

/// The photo a picture's address points at, or null when it isn't ours.
String? photoIdIn(String src) => _photoSrc.firstMatch(src)?[1];

String inlinePhoto(String id, String? caption) {
  final alt = (caption ?? '').replaceAll(RegExp(r'[\[\]\n]'), ' ').trim();
  return '![$alt](/api/photos/$id)';
}

Set<String> inlinePhotoIds(String body) => {
  for (final m in _inlinePhoto.allMatches(body)) m[1]!,
};

String removeInlinePhoto(String body, String id) => body
    .replaceAll(
      RegExp(
        '\\n*!\\[[^\\]]*\\]\\(/api/photos/${RegExp.escape(id)}(?![\\w-])'
        '[^)]*\\)\\n*',
      ),
      '\n\n',
    )
    .trim();

// The web editor keeps an extra blank line as a paragraph holding only
// "<br />". On the phone it's simply one more empty line in the text field.
final _breakParagraphs = RegExp(
  r'\n\n(?:[ \t]*<br\s*/?>[ \t]*\n\n)+',
  caseSensitive: false,
);
final _anyBreak = RegExp(r'<br\s*/?>', caseSensitive: false);

/// Stored text as it's edited here. [storedText] turns it back.
String editableText(String md) => md
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .replaceAllMapped(
      _breakParagraphs,
      (m) => '\n' * (2 + _anyBreak.allMatches(m[0]!).length),
    )
    .replaceAll(_anyBreak, '\n');

String storedText(String typed) => typed.trim().replaceAllMapped(
  RegExp(r'\n{3,}'),
  (m) => '\n\n${'<br />\n\n' * (m[0]!.length - 2)}',
);

/// Stored text as it's shown: each extra blank line stays a visible one.
/// U+200B keeps the paragraph from being dropped as empty.
String shownText(String md) => md
    .replaceAll(
      RegExp(r'^[ \t]*<br\s*/?>[ \t]*$', multiLine: true, caseSensitive: false),
      '\u200B',
    )
    .replaceAll(_anyBreak, '\\\n');

/// Plain text from Markdown, good enough for previews and counts.
String plainText(String md) => md
    .replaceAll(_anyBreak, ' ')
    .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
    .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), ' ')
    .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
    .replaceAll(
      RegExp(r'^\s{0,3}(#{1,6}|>|[-*+]|\d+[.)])\s+', multiLine: true),
      '',
    )
    .replaceAll(RegExp('[*_`~]+'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String previewOf(String md, [int max = 180]) {
  final text = plainText(md);
  if (text.length <= max) return text;
  return '${text.substring(0, max).replaceFirst(RegExp(r'\s+\S*$'), '')}…';
}

int wordCount(String md) {
  final text = plainText(md);
  return text.isEmpty ? 0 : text.split(' ').length;
}

/// Plain text around the first of [words], or the start of the text.
String snippetAround(String body, List<String> words, [int width = 160]) {
  final text = plainText(body);
  final lower = text.toLowerCase();
  final hits = [
    for (final w in words) lower.indexOf(w.toLowerCase()),
  ].where((i) => i >= 0).toList()..sort();
  if (hits.isEmpty || hits.first < width / 3) {
    return text.length > width
        ? '${text.substring(0, width).trimRight()}…'
        : text;
  }
  final start = text.lastIndexOf(' ', hits.first - width ~/ 3) + 1;
  final end = (start + width).clamp(0, text.length);
  return '…${text.substring(start, end).trimRight()}'
      '${end < text.length ? '…' : ''}';
}

/// Trims, drops a leading # and collapses spaces. Empty when nothing is left.
String cleanTagName(String name) {
  final n = name
      .replaceFirst(RegExp('^#'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return n.length > 40 ? n.substring(0, 40) : n;
}

/// Unique tag names, first spelling wins, compared without case.
List<String> uniqueTags(Iterable<String> names) {
  final seen = <String>{};
  return [
    for (final raw in names)
      if (cleanTagName(raw) case final n
          when n.isNotEmpty && seen.add(tagKey(n)))
        n,
  ];
}
