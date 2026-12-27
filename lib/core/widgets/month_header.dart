import 'dart:ui';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';

/// A month's entries under a frosted separator. The separator stays at the top
/// while its month scrolls past, and the next one pushes it away.
class MonthSection extends StatelessWidget {
  const MonthSection({
    super.key,
    required this.month,
    required this.countLabel,
    required this.first,
    required this.itemCount,
    required this.itemBuilder,
  });

  final DateTime month;
  final String countLabel;
  final bool first;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _MonthHead(
            month: month,
            countLabel: countLabel,
            topPadding: first ? 8 : 28,
            lineHeight: MediaQuery.textScalerOf(context).scale(28),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: sideInset(context, 24)),
          sliver: SliverList.builder(
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          ),
        ),
      ],
    );
  }
}

class _MonthHead extends SliverPersistentHeaderDelegate {
  const _MonthHead({
    required this.month,
    required this.countLabel,
    required this.topPadding,
    required this.lineHeight,
  });

  final DateTime month;
  final String countLabel;
  final double topPadding;
  final double lineHeight;

  /// Once stuck to the top, the space above the name closes up.
  static const _stuckPadding = 8.0;

  @override
  double get maxExtent => topPadding + lineHeight + 11;

  @override
  double get minExtent => _stuckPadding + lineHeight + 11;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      _MonthBar(month, countLabel);

  @override
  bool shouldRebuild(_MonthHead old) =>
      old.month != month ||
      old.countLabel != countLabel ||
      old.topPadding != topPadding ||
      old.lineHeight != lineHeight;
}

/// The header's content. It's a widget of its own because the delegate's
/// context misses theme changes made while another screen is on top.
class _MonthBar extends StatelessWidget {
  const _MonthBar(this.month, this.countLabel);

  final DateTime month;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          color: c.paper.withValues(alpha: 0.86),
          alignment: Alignment.bottomCenter,
          padding: EdgeInsets.symmetric(horizontal: sideInset(context, 24)),
          child: Container(
            padding: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: MonthTitle(month)),
                Text(countLabel.toUpperCase(), style: context.cap()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "December 2026" in serif, the year fainter than the month.
class MonthTitle extends StatelessWidget {
  const MonthTitle(this.month, {super.key});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: monthName(month),
        children: [
          TextSpan(
            text: ' ${month.year}',
            style: TextStyle(
              color: context.colors.faint,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      maxLines: 1,
      style: context.serif(
        22,
        line: 28,
        weight: FontWeight.w500,
        spacing: -0.01,
      ),
    );
  }
}

/// Splits [items], already in order, into runs of the same month.
List<({DateTime month, List<T> items})> groupByMonth<T>(
  List<T> items,
  DateTime Function(T item) dayOfItem,
) {
  final out = <({DateTime month, List<T> items})>[];
  for (final item in items) {
    final month = monthOf(dayOfItem(item));
    if (out.isEmpty || out.last.month != month) {
      out.add((month: month, items: []));
    }
    out.last.items.add(item);
  }
  return out;
}
