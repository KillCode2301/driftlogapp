import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

/// Draws an entry's Markdown: paragraphs, headings, lists, quotes, bold,
/// italic, links, and the entry's own photos. Single line breaks are kept.
class MarkdownView extends StatefulWidget {
  const MarkdownView(
    this.text, {
    super.key,
    this.photos = const [],
    this.onPhoto,
    this.lineHeight = 28,
    this.pulledQuotes = false,
    this.color,
    this.italic = false,
    this.wrapBlock,
  });

  final String text;
  final List<Photo> photos;
  final ValueChanged<Photo>? onPhoto;
  final double lineHeight;

  /// Sets quotes as big marked lines, for deep reflections.
  final bool pulledQuotes;
  final Color? color;
  final bool italic;

  /// Wraps each top-level block, to bring them in one after another.
  final Widget Function(int index, Widget block)? wrapBlock;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  final _links = <TapGestureRecognizer>[];

  void _dropLinks() {
    for (final l in _links) {
      l.dispose();
    }
    _links.clear();
  }

  @override
  void dispose() {
    _dropLinks();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _dropLinks();
    final nodes = md.Document(encodeHtml: false).parse(widget.text);
    final base = context.serif(
      17,
      line: widget.lineHeight,
      color: widget.color ?? context.colors.ink2,
      italic: widget.italic,
    );
    final blocks = _blocks(nodes, base);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, b) in blocks.indexed) widget.wrapBlock?.call(i, b) ?? b,
      ],
    );
  }

  List<Widget> _blocks(List<md.Node> nodes, TextStyle base) {
    final out = <Widget>[];
    void add(Widget w, {double gap = 14}) => out.add(
      Padding(
        padding: EdgeInsets.only(top: out.isEmpty ? 0 : gap),
        child: w,
      ),
    );

    for (final node in nodes) {
      if (node is! md.Element) {
        add(Text(node.textContent, style: base));
        continue;
      }
      switch (node.tag) {
        case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
          final (size, line) = switch (node.tag) {
            'h1' => (23.0, 32.0),
            'h2' => (20.0, 30.0),
            _ => (19.0, 28.0),
          };
          add(
            gap: 22,
            Semantics(
              header: true,
              child: Text.rich(
                _span(
                  node.children,
                  context.serif(
                    size,
                    line: line,
                    weight: FontWeight.w500,
                    spacing: -0.01,
                  ),
                ),
              ),
            ),
          );
        case 'ul' || 'ol':
          add(_list(node, base));
        case 'blockquote':
          add(_quote(node, base), gap: widget.pulledQuotes ? 24 : 14);
        case 'hr':
          add(Divider(height: 1, thickness: 1, color: context.colors.line));
        default:
          _paragraph(node, base).forEach(add);
      }
    }
    return out;
  }

  /// A paragraph, split wherever a photo sits in the text.
  List<Widget> _paragraph(md.Element node, TextStyle base) {
    final out = <Widget>[];
    var run = <md.Node>[];
    void flush() {
      if (run.any((n) => n.textContent.trim().isNotEmpty)) {
        out.add(Text.rich(_span(run, base)));
      }
      run = [];
    }

    for (final child in node.children ?? const <md.Node>[]) {
      if (child is md.Element && child.tag == 'img') {
        flush();
        final photo = _photo(child);
        if (photo != null) out.add(_inlinePhoto(photo));
      } else {
        run.add(child);
      }
    }
    flush();
    return out;
  }

  Photo? _photo(md.Element img) {
    final src = img.attributes['src'] ?? '';
    for (final p in widget.photos) {
      if (src == 'photo:${p.id}') return p;
    }
    return null;
  }

  Widget _inlinePhoto(Photo photo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Press(
        onTap: () => widget.onPhoto?.call(photo),
        label: photo.caption == null ? 'Open photo' : 'Photo: ${photo.caption}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: photo.aspectRatio,
            child: PhotoImage(photo),
          ),
        ),
      ),
    );
  }

  Widget _list(md.Element list, TextStyle base) {
    final ordered = list.tag == 'ol';
    var n = int.tryParse(list.attributes['start'] ?? '') ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in (list.children ?? const <md.Node>[]).indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(ordered ? '${n++}.' : ' •', style: base),
                ),
                Expanded(child: _listItem(item, base)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _listItem(md.Node item, TextStyle base) {
    final children = item is md.Element
        ? item.children ?? const <md.Node>[]
        : [item];
    // A tight list holds bare text, then perhaps a list inside it.
    final inline = children
        .takeWhile((c) => c is! md.Element || !_isBlock(c.tag))
        .toList();
    final rest = children.skip(inline.length).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (inline.isNotEmpty) Text.rich(_span(inline, base)),
        ..._blocks(rest, base),
      ],
    );
  }

  static bool _isBlock(String tag) =>
      const {'p', 'ul', 'ol', 'blockquote', 'pre', 'hr'}.contains(tag);

  Widget _quote(md.Element quote, TextStyle base) {
    final c = context.colors;
    if (!widget.pulledQuotes) {
      return Container(
        padding: const EdgeInsets.only(left: 14),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: c.chip, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _blocks(
            quote.children ?? const [],
            base.copyWith(color: c.muted),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: 32,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxHeight: 80,
                child: Text(
                  '“',
                  style: context.serif(56, line: 48, color: c.deepAccent),
                ),
              ),
            ),
          ),
          _MarkedText(
            _span(
              [
                for (final (i, p) in (quote.children ?? const []).indexed) ...[
                  if (i > 0) md.Text('\n\n'),
                  p,
                ],
              ],
              context.serif(
                24,
                line: 36,
                weight: FontWeight.w500,
                color: c.deepInk,
                italic: true,
              ),
            ),
            marker: c.deepMark,
          ),
        ],
      ),
    );
  }

  TextSpan _span(List<md.Node>? nodes, TextStyle style) {
    final c = context.colors;
    return TextSpan(
      style: style,
      children: [
        for (final n in nodes ?? const <md.Node>[])
          if (n is md.Element)
            switch (n.tag) {
              'strong' => _span(
                n.children,
                TextStyle(fontWeight: FontWeight.w600, color: c.ink),
              ),
              'em' => _span(
                n.children,
                const TextStyle(fontStyle: FontStyle.italic),
              ),
              'code' => _span(
                n.children,
                TextStyle(fontSize: 15, backgroundColor: c.line),
              ),
              'a' => _link(n),
              'br' => const TextSpan(text: '\n'),
              _ => _span(n.children, const TextStyle()),
            }
          else
            TextSpan(text: n.textContent),
      ],
    );
  }

  TextSpan _link(md.Element a) {
    final tap = TapGestureRecognizer()
      ..onTap = () {
        Clipboard.setData(ClipboardData(text: a.attributes['href'] ?? ''));
        showToast(context, 'Link copied');
      };
    _links.add(tap);
    return TextSpan(
      text: a.textContent,
      recognizer: tap,
      style: TextStyle(
        color: context.colors.ink,
        decoration: TextDecoration.underline,
        decorationColor: context.colors.faint,
      ),
    );
  }
}

/// Text with a soft marker drawn behind the lower part of each line.
class _MarkedText extends StatelessWidget {
  const _MarkedText(this.span, {required this.marker});

  final TextSpan span;
  final Color marker;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MarkerPainter(
        span,
        marker,
        MediaQuery.textScalerOf(context),
        Directionality.of(context),
      ),
      child: Text.rich(span),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.span, this.color, this.scaler, this.direction);

  final TextSpan span;
  final Color color;
  final TextScaler scaler;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final text = TextPainter(
      text: span,
      textScaler: scaler,
      textDirection: direction,
    )..layout(maxWidth: size.width);
    var top = 0.0;
    for (final line in text.computeLineMetrics()) {
      canvas.drawRect(
        Rect.fromLTRB(
          line.left,
          top + line.height * 0.6,
          line.left + line.width,
          top + line.height * 0.92,
        ),
        Paint()..color = color,
      );
      top += line.height;
    }
    text.dispose();
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.span != span || old.color != color || old.scaler != scaler;
}
