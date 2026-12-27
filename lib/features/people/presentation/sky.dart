import 'dart:math' as math;

import 'package:driftlogapp/core/theme/drift_colors.dart';
import 'package:driftlogapp/features/people/domain/constellation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// What was tapped: a person, the "You" in the middle, or empty sky.
sealed class SkyHit {}

class HitPerson extends SkyHit {
  HitPerson(this.index);
  final int index;
}

class HitYou extends SkyHit {}

class HitNothing extends SkyHit {}

class _Node {
  Offset at = Offset.zero;
  Offset speed = Offset.zero;
  double radius = 0;
  double alpha = 0;

  // Where it's heading.
  double tx = 0;
  double ty = 0;
  double toRadius = 0;
  double toAlpha = 0;

  // Where it's drawn this frame, floating included.
  Offset drawn = Offset.zero;
  double drawnRadius = 0;

  double ring = 0;
  double width = 0;
  double labelHeight = 0;
  bool stale = false;
  bool recent = false;
  bool placed = false;
}

/// 0 for today, 1 for about three years ago or longer.
double _spread(num days) =>
    math.min(1, math.log(1 + days / 20) / math.log(1 + 1100 / 20));

double _ringAt(double f) => 0.27 + 0.73 * f;

/// The moving picture of the constellation. You are in the middle; the closer
/// someone is, the more recently you wrote about them; the bigger, the more
/// entries they're in.
class Sky extends ChangeNotifier {
  Sky(this.data) {
    final order = circleOrder(SkyStats(data, 9999).pair);
    _angle = List.filled(data.names.length, 0);
    for (final (k, i) in order.indexed) {
      _angle[i] = -math.pi / 2 + k * 2.39996;
    }
    final round = [for (var i = 0; i < _angle.length; i++) i]
      ..sort(
        (a, b) =>
            (_angle[a] % (2 * math.pi)).compareTo(_angle[b] % (2 * math.pi)),
      );
    final hues = spreadHues(data.names.length);
    colors = List.filled(data.names.length, Colors.black);
    _hue = List.filled(data.names.length, 0);
    for (final (k, i) in round.indexed) {
      _hue[i] = hues[k];
      colors[i] = HSLColor.fromAHSL(
        1,
        hues[k],
        const [0.72, 0.62, 0.8][k % 3],
        const [0.52, 0.42, 0.62][k % 3],
      ).toColor();
    }
    _nodes = [for (final _ in data.names) _Node()];
  }

  final SkyData data;
  late final List<double> _angle;
  late final List<double> _hue;
  late final List<_Node> _nodes;

  /// Each person's colour.
  late final List<Color> colors;

  static final _stars = [
    for (var i = 0; i < 130; i++)
      (x: i * 0.618034 % 1, y: i * 0.754878 % 1, p: i * 2.1, z: 1 + i % 3),
  ];

  // What the page asked for.
  int _year = 0;
  int _selected = -1;
  bool _allLinks = false;
  double _inset = 0;
  bool _still = false;
  late DriftColors _c;
  TextScaler _scaler = TextScaler.noScaling;

  SkyStats? _stats;
  Size _size = Size.zero;
  Offset _centre = Offset.zero;
  double _rx = 0;
  double _ry = 0;
  double _time = 0;
  double _selectedAt = -9;
  double _linkedAt = -9;
  Offset _tilt = Offset.zero;
  Offset _tiltTo = Offset.zero;
  final _labels = <Object, TextPainter>{};

  /// Changes when people move to new places, so screen readers follow.
  int layouts = 0;

  /// [inset] is how much of the bottom a card covers. [still] draws one calm
  /// picture instead of moving.
  void show({
    required int year,
    required int selected,
    required bool allLinks,
    required double inset,
    required bool still,
    required DriftColors colors,
    required TextScaler scaler,
  }) {
    final restyled = _stats == null || _c != colors || _scaler != scaler;
    if (!restyled &&
        year == _year &&
        selected == _selected &&
        allLinks == _allLinks &&
        inset == _inset &&
        still == _still) {
      return;
    }
    if (restyled) _dropLabels();
    if (selected != _selected) _selectedAt = _time;
    if (allLinks && !_allLinks) _linkedAt = _time;
    if (_stats == null || year != _year) _stats = SkyStats(data, year);
    _year = year;
    _selected = selected;
    _allLinks = allLinks;
    _inset = inset;
    _still = still;
    _c = colors;
    _scaler = scaler;
    _layout();
  }

  void resize(Size size) {
    if (size == _size) return;
    _size = size;
    _layout();
  }

  void lean(Offset? at) => _tiltTo = at == null || _size.isEmpty
      ? Offset.zero
      : Offset(at.dx / _size.width - 0.5, at.dy / _size.height - 0.5);

  /// Moves everything on to [seconds] since the start.
  void tick(double seconds) {
    final dt = (seconds - _time).clamp(0.0, 0.05);
    _time = seconds;
    _step(dt);
    notifyListeners();
  }

  SkyHit hit(Offset at) {
    if ((at - _centre).distance < 26) return HitYou();
    var best = -1;
    var near = 16.0;
    for (final (i, n) in _nodes.indexed) {
      if (n.toAlpha == 0) continue;
      final d = math.min(
        (at - n.drawn).distance - n.radius,
        (at - n.drawn.translate(0, n.radius + 10)).distance - 4,
      );
      if (d < near) {
        near = d;
        best = i;
      }
    }
    return best < 0 ? HitNothing() : HitPerson(best);
  }

  /// Where each person in this year's picture rests.
  Iterable<({int index, Rect box})> get places sync* {
    for (final (i, n) in _nodes.indexed) {
      if (n.toAlpha == 0) continue;
      yield (
        index: i,
        box: Rect.fromCenter(
          center: Offset(n.tx, n.ty + 8),
          width: math.max(44, n.width),
          height: math.max(44, n.toRadius * 2 + 24),
        ),
      );
    }
  }

  TextPainter _label(int i, {required bool bold, Color? color}) =>
      _labels[(i, bold, color)] ??= TextPainter(
        textDirection: TextDirection.ltr,
        textScaler: _scaler,
        text: TextSpan(
          text: data.names[i],
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            color: color,
            // No colour means the paper-coloured edge behind the letters.
            foreground: color != null
                ? null
                : (Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeJoin = StrokeJoin.round
                    ..strokeWidth = 3
                    ..color = _c.paper),
          ),
        ),
      )..layout();

  void _dropLabels() {
    for (final l in _labels.values) {
      l.dispose();
    }
    _labels.clear();
  }

  @override
  void dispose() {
    _dropLabels();
    super.dispose();
  }

  /// Where everyone should be: on their ring, then nudged apart so names don't
  /// collide.
  void _layout() {
    final stats = _stats;
    if (stats == null || _size.isEmpty) return;
    layouts++;
    final width = _size.width;
    final h = _size.height - _inset;
    final k = (math.min(width, h) / 390).clamp(0.72, 1.35);
    final c = _centre = Offset(width / 2, h / 2);
    _rx = math.max(60, width / 2 - 30);
    _ry = math.max(60, h / 2 - 28);

    final live = <_Node>[];
    for (final (i, n) in _nodes.indexed) {
      final p = stats.people[i];
      if (!n.placed) {
        n
          ..at = c
          ..placed = true;
      }
      if (p.last == null) {
        n
          ..toAlpha = 0
          ..toRadius = 0
          ..tx = c.dx
          ..ty = c.dy;
        continue;
      }
      final ago = stats.daysSince(i);
      final label = _label(i, bold: false, color: _c.ink);
      n
        ..ring = _ringAt(_spread(ago))
        ..toAlpha = 1
        ..toRadius =
            (3.5 + 1.9 * math.sqrt(p.count)) * k * (_inset > 0 ? 0.82 : 1)
        ..stale = p.last!.year < _year
        ..recent = ago <= 60
        ..tx = c.dx + math.cos(_angle[i]) * _rx * n.ring
        ..ty = c.dy + math.sin(_angle[i]) * _ry * n.ring
        ..width = label.width + 6
        ..labelHeight = label.height;
      live.add(n);
    }

    for (var it = 0; it < 500; it++) {
      final settling = it < 320;
      for (final (a, m) in live.indexed) {
        for (final n in live.skip(a + 1)) {
          final dx = n.tx - m.tx;
          final dy = n.ty - m.ty;
          final reach = m.toRadius + n.toRadius;
          final ox = math.max((m.width + n.width) / 2, reach + 4) - dx.abs();
          final oy = reach + 4 + m.labelHeight - dy.abs();
          if (ox <= 0 || oy <= 0) continue;
          if (ox < oy) {
            final q = (dx < 0 ? -1 : 1) * ox * (settling ? 0.25 : 0.52);
            m.tx -= q;
            n.tx += q;
          } else {
            final q = (dy < 0 ? -1 : 1) * oy * (settling ? 0.3 : 0.52);
            m.ty -= q;
            n.ty += q;
          }
        }
        // Keep clear of "You" and its space.
        if ((m.tx - c.dx).abs() < m.width / 2 + 20 &&
            m.ty <= c.dy &&
            c.dy - m.ty < m.toRadius + 40) {
          m.ty -= (m.toRadius + 40 - (c.dy - m.ty)) * 0.5;
        }
        final off = Offset(m.tx, m.ty) - c;
        final clear = m.toRadius + 32;
        final dist = off.distance == 0 ? 1 : off.distance;
        if (dist < clear) {
          m
            ..tx = c.dx + off.dx / dist * clear
            ..ty = c.dy + off.dy / dist * clear;
        }
        if (settling) {
          final r = Offset(off.dx / _rx, off.dy / _ry).distance;
          final q = r == 0 ? 1 : r;
          final pull = 0.04 * (m.ring - q) / q;
          m
            ..tx += off.dx * pull
            ..ty += off.dy * pull;
        }
        m
          ..tx = _within(m.tx, m.width / 2 + 4, width - m.width / 2 - 4)
          ..ty = _within(m.ty, m.toRadius + 6, h - m.toRadius - 20);
      }
    }
    if (_still) _step(0);
    notifyListeners();
  }

  static double _within(double v, double low, double high) =>
      math.max(low, math.min(high, v));

  void _step(double dt) {
    _tilt += (_tiltTo - _tilt) * math.min(1, dt * 5);
    for (final (i, n) in _nodes.indexed) {
      final to = Offset(n.tx, n.ty);
      if (_still) {
        n
          ..at = to
          ..radius = n.toRadius
          ..alpha = n.toAlpha
          ..drawn = to
          ..drawnRadius = n.toRadius;
        continue;
      }
      n
        ..speed += (to - n.at) * (55 * dt) - n.speed * (9 * dt)
        ..at += n.speed * dt
        ..radius += (n.toRadius - n.radius) * math.min(1, dt * 7)
        ..alpha += (n.toAlpha - n.alpha) * math.min(1, dt * 6);
      final phase = i * 1.7;
      final depth = 1.25 - n.ring;
      final bob = math.sin(_time * (1.15 + i % 5 * 0.13) + phase);
      n
        ..drawn =
            n.at +
            Offset(math.cos(_time * 0.6 + phase * 1.4) * 1.6, bob * 3.6) +
            _tilt * (depth * 11)
        ..drawnRadius =
            n.radius *
            (1 + (n.recent ? 0.075 : 0.04) * math.sin(_time * 2.1 + phase * 2));
    }
  }

  // Drawing ------------------------------------------------------------------

  void paint(Canvas canvas) {
    final stats = _stats;
    if (stats == null || _size.isEmpty) return;
    _paintStars(canvas);
    _paintRings(canvas);
    _paintLinks(canvas, stats);
    _paintYou(canvas);

    // Far people first, so closer ones sit in front.
    final friends = _selected < 0 ? null : stats.pair[_selected];
    final order = [for (var i = 0; i < _nodes.length; i++) i]
      ..sort((a, b) => _nodes[b].ring.compareTo(_nodes[a].ring));
    for (final i in order) {
      final dim = friends != null && i != _selected && friends[i] == 0;
      _paintPerson(canvas, i, _nodes[i].alpha * (dim ? 0.18 : 1));
    }
  }

  void _paintStars(Canvas canvas) {
    for (final s in _stars) {
      final alpha = _still
          ? 0.2
          : 0.08 +
                (0.06 + 0.05 * s.z) *
                    (1 + math.sin(_time * (0.5 + s.z * 0.3) + s.p));
      final drift = _still ? 0 : _time * s.z * 0.9 + _tilt.dx * s.z * 5;
      canvas.drawCircle(
        Offset(
          (s.x * _size.width + drift) % _size.width,
          s.y * _size.height + _tilt.dy * s.z * 5,
        ),
        0.35 + s.z * 0.3,
        Paint()..color = _c.faint.withValues(alpha: alpha),
      );
    }
  }

  /// Rings at a month, half a year and about three years, each with a small
  /// comet going round.
  void _paintRings(Canvas canvas) {
    const rings = [
      (days: 30, dash: 0.0, gap: 0.0, speed: 0.09),
      (days: 180, dash: 3.0, gap: 5.0, speed: -0.055),
      (days: 1100, dash: 1.0, gap: 7.0, speed: 0.035),
    ];
    for (final (k, ring) in rings.indexed) {
      final f = _ringAt(_spread(ring.days));
      final box = Rect.fromCenter(
        center: _centre,
        width: _rx * f * 2,
        height: _ry * f * 2,
      );
      _oval(
        canvas,
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _c.faint.withValues(alpha: 0.22),
        dash: ring.dash,
        gap: ring.gap,
      );
      if (_still) continue;
      for (var q = 0; q < 9; q++) {
        final a = _time * ring.speed + k * 2 - q * 0.035 * ring.speed.sign;
        canvas.drawCircle(
          _centre +
              Offset(math.cos(a) * box.width / 2, math.sin(a) * box.height / 2),
          1.7 * (1 - q / 14),
          Paint()..color = _c.faint.withValues(alpha: 0.5 * (1 - q / 9)),
        );
      }
    }
  }

  static void _oval(
    Canvas canvas,
    Rect box,
    Paint paint, {
    double dash = 0,
    double gap = 0,
  }) {
    if (dash == 0) return canvas.drawOval(box, paint);
    final around = math.pi * (box.width + box.height) / 2;
    final steps = (around / (dash + gap)).round();
    if (steps == 0) return;
    final turn = 2 * math.pi / steps;
    for (var i = 0; i < steps; i++) {
      canvas.drawArc(box, i * turn, turn * dash / (dash + gap), false, paint);
    }
  }

  double _grown(double since) => _still
      ? 1
      : 1 - math.pow(1 - ((_time - since) / 0.65).clamp(0, 1), 3).toDouble();

  void _paintLinks(Canvas canvas, SkyStats stats) {
    if (_selected >= 0) {
      final friends = stats.pair[_selected];
      final m = _nodes[_selected];
      final grown = _grown(_selectedAt);
      final most = friends.fold(1, math.max);
      for (final (j, count) in friends.indexed) {
        if (count == 0) continue;
        final share = count / most;
        _link(
          canvas,
          m,
          _nodes[j],
          grown,
          0.35 + 0.6 * share,
          0.8 + 2.4 * share,
          colors[j],
        );
        if (_still || grown < 1) continue;
        final u = (_time * 0.45 + j * 0.17) % 1;
        canvas.drawCircle(
          _bend(m, _nodes[j], u),
          1.8,
          Paint()..color = colors[j].withValues(alpha: math.sin(u * math.pi)),
        );
      }
    } else if (_allLinks) {
      final grown = _grown(_linkedAt);
      for (var i = 0; i < _nodes.length; i++) {
        for (var j = i + 1; j < _nodes.length; j++) {
          final count = stats.pair[i][j];
          if (count == 0) continue;
          final w = math.min(1, math.sqrt(count) / 4);
          _link(
            canvas,
            _nodes[i],
            _nodes[j],
            grown,
            0.12 + 0.4 * w,
            0.5 + 1.6 * w,
            colors[i],
          );
        }
      }
    }
  }

  Offset _bend(_Node m, _Node n, double u) {
    final middle = (m.drawn + n.drawn) / 2;
    final pulled = middle + (_centre - middle) * 0.18;
    final v = 1 - u;
    return m.drawn * (v * v) + pulled * (2 * v * u) + n.drawn * (u * u);
  }

  void _link(
    Canvas canvas,
    _Node m,
    _Node n,
    double grown,
    double alpha,
    double thick,
    Color color,
  ) {
    final path = Path()..moveTo(m.drawn.dx, m.drawn.dy);
    for (var k = 1; k <= 20; k++) {
      final p = _bend(m, n, k / 20 * grown);
      path.lineTo(p.dx, p.dy);
    }
    final paint = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        path,
        paint
          ..strokeWidth = thick
          ..color = color.withValues(alpha: alpha),
      )
      ..drawPath(
        path,
        paint
          ..strokeWidth = thick * 3.5
          ..color = color.withValues(alpha: alpha * 0.09),
      );
  }

  void _glow(Canvas canvas, Offset at, double r, Color color, double alpha) {
    if (r <= 0) return;
    final box = Rect.fromCircle(center: at, radius: r * 2.2);
    canvas.drawCircle(
      at,
      r * 2.2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
          stops: const [0.6 / 2.2, 1],
        ).createShader(box),
    );
  }

  void _paintYou(Canvas canvas) {
    final r = _still ? 21.0 : 21 * (1 + 0.045 * math.sin(_time * 1.6));
    _glow(
      canvas,
      _centre,
      r,
      _c.isDark ? Colors.white : Colors.black,
      _c.isDark ? 0.16 : 0.09,
    );
    if (!_still) {
      for (final off in const [0, 0.5]) {
        final u = (_time / 4 + off) % 1;
        canvas.drawCircle(
          _centre,
          r + u * 30,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = _c.ink.withValues(alpha: 0.28 * (1 - u)),
        );
      }
    }
    canvas.drawCircle(_centre, r, Paint()..color = _c.ink);
    final label = _labels['you'] ??= TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'You',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _c.paper,
        ),
      ),
    )..layout();
    label.paint(canvas, _centre - label.size.center(Offset.zero));
  }

  void _paintPerson(Canvas canvas, int i, double alpha) {
    if (alpha < 0.02) return;
    final n = _nodes[i];
    final at = n.drawn;
    final r = math.max(0.0, n.drawnRadius);
    final color = colors[i];
    // Everything but the letters fades by its own paint; a layer per person
    // would cost far more.
    Color faded(Color c) => c.withValues(alpha: c.a * alpha);

    if (n.recent) {
      final beat = _still ? 0 : 0.6 * math.sin(_time * 2.1 + i * 3.4);
      _glow(
        canvas,
        at,
        r,
        color,
        ((_c.isDark ? 0.42 : 0.3) * (1 + beat) * alpha).clamp(0, 1),
      );
    }
    if (n.stale) {
      final pale = HSLColor.fromAHSL(
        1,
        _hue[i],
        _c.isDark ? 0.35 : 0.6,
        _c.isDark ? 0.16 : 0.93,
      ).toColor();
      canvas.drawCircle(at, r, Paint()..color = faded(pale));
      _oval(
        canvas,
        Rect.fromCircle(center: at, radius: r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = faded(color),
        dash: 3,
        gap: 3,
      );
    } else {
      canvas.drawCircle(at, r, Paint()..color = faded(color));
    }
    if (i == _selected) {
      canvas.drawCircle(
        at,
        r + 5 + (_still ? 0 : math.sin(_time * 3) * 1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = faded(color),
      );
    }

    final bold = i == _selected;
    final edge = _label(i, bold: bold);
    final letters = _label(i, bold: bold, color: n.stale ? _c.faint : _c.ink);
    final corner = at + Offset(-letters.width / 2, r + 3);
    if (alpha < 0.98) {
      canvas.saveLayer(
        (corner & letters.size).inflate(3),
        Paint()..color = Colors.black.withValues(alpha: alpha),
      );
    }
    edge.paint(canvas, corner);
    letters.paint(canvas, corner);
    if (alpha < 0.98) canvas.restore();
  }
}

class SkyPainter extends CustomPainter {
  SkyPainter(this.sky, {required this.layouts, required this.onSelect})
    : super(repaint: sky);

  final Sky sky;
  final int layouts;
  final ValueChanged<int> onSelect;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    sky.paint(canvas);
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.sky != sky;

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (_) => [
        for (final p in sky.places)
          CustomPainterSemantics(
            rect: p.box,
            properties: SemanticsProperties(
              button: true,
              label: sky.data.names[p.index],
              textDirection: TextDirection.ltr,
              onTap: () => onSelect(p.index),
            ),
          ),
      ];

  @override
  bool shouldRebuildSemantics(SkyPainter oldDelegate) =>
      oldDelegate.sky != sky || oldDelegate.layouts != layouts;
}
