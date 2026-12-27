import 'dart:async';
import 'dart:math' as math;

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/features/people/domain/constellation.dart';
import 'package:driftlogapp/features/people/presentation/sky.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _yearStep = Duration(milliseconds: 1900);

/// The people in the journal as a night sky, with a slider for the years.
class ConstellationPage extends StatefulWidget {
  const ConstellationPage({super.key});

  @override
  State<ConstellationPage> createState() => _ConstellationPageState();
}

class _ConstellationPageState extends State<ConstellationPage>
    with SingleTickerProviderStateMixin {
  final _cardKey = GlobalKey();
  late final Ticker _ticker = createTicker(
    (t) => _sky!.tick(t.inMicroseconds / Duration.microsecondsPerSecond),
  );
  JournalStore? _store;
  List<Tag> _people = const [];
  Sky? _sky;
  late int _year;
  int _selected = -1;
  bool _allLinks = false;
  double _inset = 0;
  Timer? _playing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.journal;
    if (_store == null) {
      _store = store;
      _people = store.people;
      final all = store.entries.reversed;
      _sky = Sky(
        SkyData(
          names: [for (final p in _people) p.name],
          today: store.today,
          firstYear: (all.firstOrNull?.day ?? store.today).year,
          entries: [
            for (final e in all)
              if (_whoIn(e) case final who when who.isNotEmpty)
                (day: e.day, who: who),
          ],
        ),
      );
      _year = _sky!.data.lastYear;
    }
    if (context.reduceMotion) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  List<int> _whoIn(Entry e) => [
    for (final (i, p) in _people.indexed)
      if (e.hasTag(p.name)) i,
  ];

  @override
  void dispose() {
    _playing?.cancel();
    _ticker.dispose();
    _sky?.dispose();
    super.dispose();
  }

  void _stop() {
    _playing?.cancel();
    _playing = null;
  }

  void _play() {
    final data = _sky!.data;
    if (_playing != null) return setState(_stop);
    setState(() {
      if (_year >= data.lastYear) {
        _year = data.entries.firstOrNull?.day.year ?? data.firstYear;
      }
      _playing = Timer.periodic(_yearStep, (_) {
        setState(() {
          if (_year < data.lastYear) _year++;
          if (_year >= data.lastYear) _stop();
        });
      });
    });
  }

  void _toggleLinks() => setState(() {
    _allLinks = _selected >= 0 || !_allLinks;
    _selected = -1;
  });

  void _select(int i) => setState(() => _selected = i);

  void _onTap(Offset at) => switch (_sky!.hit(at)) {
    HitYou() => _toggleLinks(),
    HitPerson(:final index) => _select(index),
    HitNothing() => _select(-1),
  };

  /// The sky moves up to make room for the card, once its height is known.
  void _measureCard() {
    if (!mounted) return;
    final card = _cardKey.currentContext?.size;
    final inset = card == null ? 0.0 : card.height + 10;
    if (inset != _inset) setState(() => _inset = inset);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sky = _sky!;
    final data = sky.data;
    final stats = SkyStats(data, _year);
    final count = stats.people.where((p) => p.count > 0).length;
    final shown = _selected >= 0 && stats.people[_selected].count > 0
        ? _selected
        : -1;
    final oneYear = data.firstYear == data.lastYear;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureCard());
    sky.show(
      year: _year,
      selected: shown,
      allLinks: _allLinks,
      inset: _inset,
      still: context.reduceMotion,
      colors: c,
      scaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
    );

    return StatusBarStyle(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const PageHeader(backLabel: 'People'),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: sideInset(context, 24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Your people',
                              style: context.serif(
                                28,
                                line: 36,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            '${plural(count, 'person', 'people')} '
                            '${_year == data.lastYear ? 'so far' : 'by the end of $_year'}',
                            style: context.sans(13, color: c.faint),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$_year',
                      style: context.serif(34, line: 40, tabular: true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          sky.resize(box.biggest);
                          return Listener(
                            onPointerMove: (e) => sky.lean(e.localPosition),
                            onPointerUp: (_) => sky.lean(null),
                            onPointerCancel: (_) => sky.lean(null),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              excludeFromSemantics: true,
                              onTapUp: (d) => _onTap(d.localPosition),
                              child: CustomPaint(
                                size: box.biggest,
                                painter: SkyPainter(
                                  sky,
                                  layouts: sky.layouts,
                                  onSelect: _select,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (count == 0)
                      Align(
                        alignment: const Alignment(0, 0.4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            data.entries.isEmpty
                                ? 'No one yet. People appear once they’re in an entry.'
                                : 'No one yet. Your first person shows up in '
                                      '${data.entries.first.day.year}.',
                            textAlign: TextAlign.center,
                            style: context.sans(14, color: c.faint),
                          ),
                        ),
                      ),
                    Positioned(
                      left: sideInset(context, 12),
                      right: sideInset(context, 12),
                      bottom: 6,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.08),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: shown < 0
                            ? const SizedBox.shrink()
                            : KeyedSubtree(
                                key: ValueKey(shown),
                                child: _PersonCard(
                                  key: _cardKey,
                                  sky: sky,
                                  stats: stats,
                                  index: shown,
                                  year: _year,
                                  onOpen: () => context.push(
                                    Routes.person(_people[shown].id),
                                  ),
                                  onSelect: _select,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  sideInset(context, 18),
                  6,
                  sideInset(context, 18),
                  12,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Press(
                          label: _playing == null
                              ? 'Play through the years'
                              : 'Pause',
                          onTap: oneYear ? null : _play,
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.card,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.field),
                            ),
                            child: DriftIcon(
                              _playing == null
                                  ? DriftIcons.play
                                  : DriftIcons.pause,
                              size: 20,
                              color: oneYear ? c.faint : c.ink,
                            ),
                          ),
                        ),
                        Expanded(child: _yearSlider(context, data, oneYear)),
                        Press(
                          selected: _allLinks,
                          onTap: _toggleLinks,
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _allLinks ? c.ink : c.card,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: _allLinks ? c.ink : c.field,
                              ),
                            ),
                            child: Text(
                              'All links',
                              style: context.sans(
                                13,
                                color: _allLinks ? c.paper : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Closer: written about more recently · Bigger: more entries\n'
                      'Dashed: not written about that year',
                      textAlign: TextAlign.center,
                      style: context.sans(11, line: 16, color: c.faint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _yearSlider(BuildContext context, SkyData data, bool oneYear) {
    final c = context.colors;
    return SliderTheme(
      data: SliderThemeData(
        trackHeight: 2,
        activeTrackColor: c.ink,
        inactiveTrackColor: c.chip,
        disabledActiveTrackColor: c.chip,
        disabledInactiveTrackColor: c.chip,
        disabledThumbColor: c.faint,
        thumbColor: c.ink,
        overlayColor: c.ink.withValues(alpha: 0.08),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 9,
          elevation: 0,
          pressedElevation: 0,
        ),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: Slider(
        min: data.firstYear.toDouble(),
        max: oneYear ? data.lastYear + 1 : data.lastYear.toDouble(),
        divisions: math.max(1, data.lastYear - data.firstYear),
        value: _year.toDouble(),
        semanticFormatterCallback: (v) => '${v.round()}',
        onChanged: oneYear
            ? null
            : (v) => setState(() {
                _stop();
                _year = v.round();
              }),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    super.key,
    required this.sky,
    required this.stats,
    required this.index,
    required this.year,
    required this.onOpen,
    required this.onSelect,
  });

  final Sky sky;
  final SkyStats stats;
  final int index;
  final int year;
  final VoidCallback onOpen;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = sky.data;
    final p = stats.people[index];
    final color = sky.colors[index];
    final friends = stats.oftenWith(index);
    final most = p.perYear.values.fold(1, math.max);

    Widget dot(Color color) => Container(
      width: 9,
      height: 9,
      margin: const EdgeInsets.only(right: 7),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    Widget fact(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: context.sans(15, weight: FontWeight.w500, tabular: true),
          ),
          Text(label, style: context.sans(12, line: 16, color: c.faint)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Press(
                  onTap: onOpen,
                  child: Row(
                    children: [
                      dot(color),
                      Flexible(
                        child: Text(
                          data.names[index],
                          style: context.serif(19, weight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 4),
                      DriftIcon(DriftIcons.forward, size: 14, color: c.faint),
                    ],
                  ),
                ),
              ),
              IconAction(
                icon: DriftIcons.close,
                size: 18,
                color: c.faint,
                label: 'Close',
                onTap: () => onSelect(-1),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    fact(
                      '${p.count}',
                      '${p.count == 1 ? 'entry' : 'entries'}'
                          '${p.inYear == 0 ? '' : ', ${p.inYear} in $year'}',
                    ),
                    fact(shortDay(p.first!), 'first written'),
                    fact(shortDay(p.last!), 'last written'),
                  ],
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var y = data.firstYear; y <= data.lastYear; y++)
                        Expanded(
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                height: math.max(
                                  2,
                                  (p.perYear[y] ?? 0) / most * 20,
                                ),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(
                                    alpha: y == year ? 1 : 0.35,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              Text(
                                '’${pad2(y % 100)}',
                                style: context.sans(
                                  10,
                                  line: 14,
                                  color: c.faint,
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      friends.isEmpty ? 'No shared entries yet' : 'Often with',
                      style: context.sans(12, color: c.faint),
                    ),
                    for (final f in friends)
                      Press(
                        onTap: () => onSelect(f.index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: c.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              dot(sky.colors[f.index]),
                              Text(
                                data.names[f.index],
                                style: context.sans(13),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${f.count}',
                                style: context.sans(13, color: c.faint),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
