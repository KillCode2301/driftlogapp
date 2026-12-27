import 'dart:math' as math;

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/people_marks.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/special_marks.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Letters and deep reflections have a card of their own in every list. This
/// is that card, or null for an ordinary entry. [more] shows under the card's
/// face, such as a search snippet.
Widget? specialTile(Entry entry, {bool compact = false, Widget? more}) {
  if (entry.letter) return _LetterTile(entry, compact: compact, more: more);
  if (entry.deep) return _DeepTile(entry, compact: compact, more: more);
  return null;
}

double _faceHeight(BuildContext context, {required bool compact}) =>
    MediaQuery.textScalerOf(context).scale(compact ? 136 : 170);

class _LetterTile extends StatelessWidget {
  const _LetterTile(this.entry, {required this.compact, this.more});

  final Entry entry;
  final bool compact;
  final Widget? more;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final heading = letterHeading(entry.title, entry.day);
    final flap = compact ? 50.0 : 64.0;
    final seal = compact ? 24.0 : 30.0;
    return Padding(
      padding: compact
          ? const EdgeInsets.symmetric(vertical: 10)
          : const EdgeInsets.only(top: 16, bottom: 6),
      child: Press(
        scale: 0.985,
        pressedOpacity: 0.8,
        label: 'Open letter to My Someone, $heading',
        onTap: () => context.push(Routes.entry(entry.id)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x30000000),
                blurRadius: 22,
                spreadRadius: -12,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.letterCard,
              borderRadius: BorderRadius.circular(14),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.letterLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _faceHeight(context, compact: compact),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: flap,
                        child: CustomPaint(
                          painter: _FlapPainter(c.letterFlap, c.letterLine),
                        ),
                      ),
                      Positioned(
                        top: compact ? 36 : 46,
                        left: 0,
                        right: 0,
                        child: Center(child: Seal(size: seal)),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 16,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'To My Someone',
                                    style: context.serif(
                                      13,
                                      color: c.letterAccent,
                                      italic: true,
                                    ),
                                  ),
                                  Text(
                                    heading,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.serif(
                                      compact ? 18 : 21,
                                      line: compact ? 24 : 28,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                'Sealed ${entry.day.day} ${shortMonth(entry.day)}'
                                    .toUpperCase(),
                                style: context.sans(
                                  11,
                                  color: c.faint,
                                  spacing: 0.08,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (more != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.line)),
                    ),
                    child: more,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlapPainter extends CustomPainter {
  const _FlapPainter(this.fill, this.line);

  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(size.width / 2, size.height * 0.95)
      ..lineTo(size.width, 0);
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_FlapPainter old) => old.fill != fill || old.line != line;
}

class _DeepTile extends StatelessWidget {
  const _DeepTile(this.entry, {required this.compact, this.more});

  final Entry entry;
  final bool compact;
  final Widget? more;

  @override
  Widget build(BuildContext context) {
    final c = context.colors.onDeepPaper;
    final others = [
      for (final t in entry.tags)
        if (tagKey(t) != tagKey(deepTag)) t,
    ];
    final mood = entry.mood;
    final small = context.sans(12, line: 18, color: c.faint);
    return Padding(
      padding: compact
          ? const EdgeInsets.symmetric(vertical: 10)
          : const EdgeInsets.only(top: 16, bottom: 6),
      child: Press(
        scale: 0.985,
        pressedOpacity: 0.8,
        label:
            'Open ${entry.title == null ? 'a' : '${entry.title}, a'} deep '
            'reflection from ${cardDay(entry.day)}',
        onTap: () => context.push(Routes.entry(entry.id)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: c.deepBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.deepLine),
                boxShadow: [
                  BoxShadow(
                    color: c.deepShadow,
                    blurRadius: 22,
                    spreadRadius: -14,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: _faceHeight(context, compact: compact),
                    padding: compact
                        ? const EdgeInsets.fromLTRB(16, 15, 48, 13)
                        : const EdgeInsets.fromLTRB(20, 19, 52, 17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          maxLines: 1,
                          TextSpan(
                            text: 'DEEP REFLECTION',
                            children: [
                              TextSpan(
                                text: '  · ${cardDay(entry.day).toUpperCase()}',
                                style: TextStyle(color: c.faint),
                              ),
                            ],
                          ),
                          style: context.sans(
                            11,
                            line: 16,
                            color: c.deepAccent,
                            weight: FontWeight.w500,
                            spacing: 0.1,
                          ),
                        ),
                        if (entry.title != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              entry.title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.serif(
                                compact ? 18 : 20,
                                line: compact ? 24 : 27,
                                weight: FontWeight.w500,
                                color: c.ink,
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Text(
                            entry.preview,
                            maxLines: compact ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.serif(
                              15,
                              line: 23,
                              color: c.ink2,
                              italic: true,
                            ),
                          ),
                        ),
                        if (mood != null || others.isNotEmpty)
                          Row(
                            children: [
                              if (mood != null) ...[
                                MoodDot(mood, size: 8),
                                const SizedBox(width: 8),
                                Text(mood.label, style: small),
                              ],
                              if (others.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    '${mood == null ? '' : '  ·  '}'
                                    '${others.join(', ')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: small,
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (more != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.deepLine)),
                      ),
                      child: more,
                    ),
                ],
              ),
            ),
            Positioned(
              top: -6,
              right: compact ? 18 : 22,
              child: _RibbonDrop(height: compact ? 52 : 64),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets a card's ribbon drop in and swing the first time it scrolls into view.
class _RibbonDrop extends StatefulWidget {
  const _RibbonDrop({required this.height});

  final double height;

  @override
  State<_RibbonDrop> createState() => _RibbonDropState();
}

class _RibbonDropState extends State<_RibbonDrop>
    with SingleTickerProviderStateMixin {
  late final _at = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2050),
  );
  ScrollPosition? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) _at.value = 1;
    _scroll?.removeListener(_check);
    _scroll = Scrollable.maybeOf(context)?.position;
    _scroll?.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!mounted || _at.isAnimating || _at.isCompleted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y > MediaQuery.sizeOf(context).height - widget.height) return;
    _scroll?.removeListener(_check);
    _at.forward();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_check);
    _at.dispose();
    super.dispose();
  }

  static final _drop = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 6),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.06,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 22,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0), weight: 9),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 63),
  ]);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _at,
      child: Ribbon(width: 14, height: widget.height),
      builder: (context, child) {
        // The swing starts once the ribbon is down, and dies away.
        final u = ((_at.value - 0.32) / 0.68).clamp(0.0, 1.0);
        final swing = math.sin(u * math.pi * 4.5) * (1 - u) * (1 - u) * 0.11;
        return Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.diagonal3Values(1, _drop.evaluate(_at), 1)
            ..rotateZ(swing),
          child: child,
        );
      },
    );
  }
}
