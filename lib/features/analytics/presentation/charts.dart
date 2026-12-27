import 'dart:math' as math;

import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:material_ui/material_ui.dart';

/// [label] sits under the bar and [name] in the line above the chart.
typedef Bar = ({String label, String name, int value});

/// Thin bars on a faint baseline. Tapping a bar shows its name and value in
/// the line above; otherwise that line shows [summary].
class BarChart extends StatefulWidget {
  const BarChart({
    super.key,
    required this.bars,
    required this.say,
    required this.summary,
    this.height = 112,
  });

  final List<Bar> bars;
  final String Function(int value) say;
  final String summary;
  final double height;

  @override
  State<BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<BarChart> {
  int? _active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bars = widget.bars;
    final top = bars.map((b) => b.value).fold(1, math.max);
    final picked = _active == null ? null : bars[_active!];
    final readout = context.sans(13, line: 20, tabular: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: picked == null
              ? Text(widget.summary, style: readout.copyWith(color: c.faint))
              : Row(
                  children: [
                    Expanded(child: Text(picked.name, style: readout)),
                    Text(widget.say(picked.value), style: readout),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, b) in bars.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '${b.name}: ${widget.say(b.value)}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _active = _active == i ? null : i),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedOpacity(
                          opacity: _active == null || _active == i ? 1 : 0.3,
                          duration: const Duration(milliseconds: 160),
                          child: Container(
                            height: b.value == 0
                                ? 0
                                : math.max(
                                    3,
                                    b.value / top * (widget.height - 5),
                                  ),
                            constraints: const BoxConstraints(maxWidth: 28),
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: c.ink,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final (i, b) in bars.indexed)
                Expanded(
                  child: Text(
                    b.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: context.sans(
                      11,
                      color: _active == i ? c.ink : c.faint,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A labelled row with a thin bar under it, for tags and years.
class MeterRow extends StatelessWidget {
  const MeterRow({
    super.key,
    required this.label,
    required this.share,
    required this.text,
    this.detail,
    this.onTap,
  });

  final String label;

  /// How much of the bar is filled, from 0 to 1.
  final double share;
  final String text;
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.sans(15),
                ),
              ),
              const SizedBox(width: 12),
              Text.rich(
                TextSpan(
                  text: text,
                  children: [
                    if (detail != null)
                      TextSpan(
                        text: ' · $detail',
                        style: TextStyle(color: c.faint),
                      ),
                  ],
                ),
                style: context.sans(13, color: c.muted, tabular: true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 3,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: c.line,
              borderRadius: BorderRadius.circular(99),
            ),
            child: FractionallySizedBox(
              widthFactor: share.clamp(0.02, 1),
              child: Container(
                decoration: BoxDecoration(
                  color: c.ink,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? row : Press.row(onTap: onTap, child: row);
  }
}
