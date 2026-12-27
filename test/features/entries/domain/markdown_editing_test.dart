import 'package:driftlogapp/features/entries/domain/markdown_editing.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads a draft from text with the selection marked by one or two bars.
Draft d(String marked) {
  final start = marked.indexOf('|');
  final text = marked.replaceAll('|', '');
  final end = marked.lastIndexOf('|');
  return (text: text, start: start, end: end == start ? start : end - 1);
}

String show(Draft d) => d.start == d.end
    ? d.text.replaceRange(d.start, d.start, '|')
    : d.text
          .replaceRange(d.end, d.end, '|')
          .replaceRange(d.start, d.start, '|');

void main() {
  test('toggleMark wraps, and takes the marks off again', () {
    final on = toggleMark(d('a |word| here'), '**');
    expect(show(on), 'a **|word|** here');
    expect(formatAt(on).bold, isTrue);
    expect(show(toggleMark(on, '**')), 'a |word| here');
  });

  test('bold does not count as italic', () {
    final f = formatAt(d('**bo|ld**'));
    expect((f.bold, f.italic), (true, false));
    expect(formatAt(d('*it|alic*')).italic, isTrue);
    expect(formatAt(d('**bold** pl|ain')).bold, isFalse);
  });

  test('toggleLines makes, swaps and removes a prefix', () {
    expect(show(toggleLines(d('milk|'), LineKind.bullet)), '- milk|');
    expect(show(toggleLines(d('- milk|'), LineKind.quote)), '> milk|');
    expect(show(toggleLines(d('- milk|'), LineKind.bullet)), 'milk|');
    expect(show(toggleLines(d('|- milk'), LineKind.bullet)), '|milk');
  });

  test('toggleLines numbers every selected line', () {
    expect(
      toggleLines(d('x\n|one\ntwo|\ny'), LineKind.number).text,
      'x\n1. one\n2. two\ny',
    );
  });

  test('addLink uses the selection, and adds a scheme when missing', () {
    expect(addLink(d('see |this|'), 'a.co').text, 'see [this](https://a.co)');
    expect(
      addLink(d('|'), 'mailto:a@b.co').text,
      '[mailto:a@b.co](mailto:a@b.co)',
    );
  });

  test('insertBlock gives the block a paragraph of its own', () {
    expect(show(insertBlock(d('o|ne\ntwo'), 'P')), 'one\n\nP\n\n|two');
    expect(show(insertBlock(d('|'), 'P')), 'P\n\n|');
  });

  test('continueList carries on, counts up, and ends on an empty item', () {
    expect(show(continueList(d('- a\n|'))!), '- a\n- |');
    expect(show(continueList(d('9. a\n|'))!), '9. a\n10. |');
    expect(show(continueList(d('- a\n- \n|'))!), '- a\n|');
    expect(continueList(d('plain\n|')), isNull);
    expect(continueList(d('## head\n|')), isNull);
  });
}
