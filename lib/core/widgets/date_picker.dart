import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:material_ui/material_ui.dart';

/// What came back from the sheet. A null [value] means it was cleared.
typedef PickedDate = ({DateTime? value});

/// Driftlog's own date sheet: a month calendar and, with [withTime], two time
/// wheels. Returns null when it's closed without choosing.
Future<PickedDate?> pickDate(
  BuildContext context, {
  required String title,
  required DateTime now,
  DateTime? value,
  bool withTime = false,
  bool clearable = false,
}) => showDriftSheet<PickedDate>(
  context,
  (_) => _DateSheet(
    title: title,
    now: now,
    value: value,
    withTime: withTime,
    clearable: clearable,
  ),
);

class _DateSheet extends StatefulWidget {
  const _DateSheet({
    required this.title,
    required this.now,
    required this.value,
    required this.withTime,
    required this.clearable,
  });

  final String title;
  final DateTime now;
  final DateTime? value;
  final bool withTime;
  final bool clearable;

  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late DateTime _day = dayOf(widget.value ?? widget.now);
  late DateTime _month = monthOf(_day);
  late final _hour = FixedExtentScrollController(
    initialItem: (widget.value ?? widget.now).hour,
  );
  late final _minute = FixedExtentScrollController(
    initialItem: (widget.value ?? widget.now).minute,
  );

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _jumpToNow() {
    setState(() {
      _day = dayOf(widget.now);
      _month = monthOf(_day);
    });
    if (!widget.withTime) return;
    for (final (wheel, n) in [
      (_hour, widget.now.hour),
      (_minute, widget.now.minute),
    ]) {
      wheel.animateToItem(
        n,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _done() => Navigator.pop<PickedDate>(context, (
    value: widget.withTime
        ? DateTime(
            _day.year,
            _day.month,
            _day.day,
            _hour.selectedItem,
            _minute.selectedItem,
          )
        : _day,
  ));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CapLabel(widget.title, size: 12),
                          const SizedBox(height: 2),
                          Text(
                            monthLabel(_month),
                            style: context.serif(20, line: 28),
                          ),
                        ],
                      ),
                    ),
                    IconAction(
                      icon: DriftIcons.back,
                      size: 20,
                      label: 'Previous month',
                      onTap: () =>
                          setState(() => _month = addMonths(_month, -1)),
                    ),
                    IconAction(
                      icon: DriftIcons.forward,
                      size: 20,
                      label: 'Next month',
                      onTap: () =>
                          setState(() => _month = addMonths(_month, 1)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MonthGrid(
                  month: _month,
                  rowHeight: 44,
                  dayBuilder: (day) => _dayButton(context, day),
                ),
                if (widget.withTime) ...[
                  Divider(height: 33, color: c.line),
                  const CapLabel('Time', size: 12),
                  const SizedBox(height: 8),
                  _timeWheels(context),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    TextAction(
                      widget.withTime ? 'Now' : 'Today',
                      size: 15,
                      padding: const EdgeInsets.all(12),
                      onTap: _jumpToNow,
                    ),
                    if (widget.clearable && widget.value != null)
                      TextAction(
                        'Clear',
                        size: 15,
                        padding: const EdgeInsets.all(12),
                        onTap: () =>
                            Navigator.pop<PickedDate>(context, (value: null)),
                      ),
                    const Spacer(),
                    PillButton.filled('Done', height: 44, onTap: _done),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayButton(BuildContext context, DateTime day) {
    final c = context.colors;
    final selected = day == _day;
    return Press(
      onTap: () => setState(() => _day = day),
      label: longDay(day),
      selected: selected,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? c.ink : null,
          border: !selected && day == dayOf(widget.now)
              ? Border.all(color: c.chip)
              : null,
        ),
        child: Text(
          '${day.day}',
          style: context.sans(
            15,
            color: selected ? c.paper : c.ink,
            weight: selected ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _timeWheels(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 44,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: context.colors.line.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Wheel(controller: _hour, count: 24, label: 'Hour'),
              Text(' : ', style: context.serif(22)),
              _Wheel(controller: _minute, count: 60, label: 'Minute'),
            ],
          ),
        ],
      ),
    );
  }
}

/// A scroll-and-snap column of two-digit numbers.
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.controller,
    required this.count,
    required this.label,
  });

  final FixedExtentScrollController controller;
  final int count;
  final String label;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late int _at = widget.controller.initialItem;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: widget.label,
      value: pad2(_at),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (box) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: [0, 0.3, 0.7, 1],
        ).createShader(box),
        child: SizedBox(
          width: 80,
          child: ListWheelScrollView.useDelegate(
            controller: widget.controller,
            itemExtent: 44,
            diameterRatio: 100,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (n) => setState(() => _at = n),
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: widget.count,
              builder: (context, n) => Center(
                child: Text(
                  pad2(n),
                  style: context.serif(
                    22,
                    color: n == _at ? c.ink : c.faint,
                    tabular: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Six weeks of a month under their weekday initials.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.rowHeight,
    required this.dayBuilder,
  });

  final DateTime month;
  final double rowHeight;
  final Widget Function(DateTime day) dayBuilder;

  @override
  Widget build(BuildContext context) {
    final cells = monthCells(month);
    return Column(
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (final w in weekdayInitials)
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: context.sans(12, color: context.colors.faint),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (var week = 0; week < 6; week++)
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (final day in cells.skip(week * 7).take(7))
                  Expanded(
                    child: day == null
                        ? const SizedBox()
                        : Center(child: dayBuilder(day)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A box showing a chosen day, for the search filters.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.now,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final DateTime now;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = value == null ? 'Any day' : shortDay(value!);
    return Press(
      label: '$label: $text',
      onTap: () async {
        final picked = await pickDate(
          context,
          title: label,
          now: now,
          value: value,
          clearable: true,
        );
        if (picked != null) onChanged(picked.value);
      },
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.card,
          border: Border.all(color: c.field),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.sans(
                  16,
                  line: 22,
                  color: value == null ? c.faint : c.ink,
                ),
              ),
            ),
            DriftIcon(DriftIcons.calendar, size: 16, color: c.faint),
          ],
        ),
      ),
    );
  }
}
