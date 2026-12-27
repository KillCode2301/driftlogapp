import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:material_ui/material_ui.dart';

/// A small coloured dot for an entry's mood.
class MoodDot extends StatelessWidget {
  const MoodDot(this.mood, {super.key, this.size = 7});

  final Mood? mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: mood == null ? null : 'Mood: ${mood!.label}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Mood.colorOf(mood, context.colors),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// A short run of mood dots, oldest first.
class MoodDots extends StatelessWidget {
  const MoodDots(this.moods, {super.key, required this.label, this.size = 7});

  final List<Mood?> moods;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '$label: ${moods.map((m) => m?.label.toLowerCase() ?? 'no mood').join(', ')}',
      excludeSemantics: true,
      child: Wrap(
        spacing: 4,
        children: [for (final m in moods) MoodDot(m, size: size)],
      ),
    );
  }
}

/// A round initial for someone with no photo.
class Monogram extends StatelessWidget {
  const Monogram(this.name, {super.key, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.tag,
          shape: BoxShape.circle,
          border: Border.all(color: c.line),
        ),
        child: Text(
          name.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: context.serif(
            size * 0.4,
            line: size * 0.4 * 1.2,
            weight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Open storylines get a ring; finished ones a tick.
class StoryMark extends StatelessWidget {
  const StoryMark({super.key, required this.open, this.withLabel = false});

  final bool open;
  final bool withLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (open)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.ink, width: 1.5),
            ),
          )
        else
          DriftIcon(DriftIcons.check, size: 13, color: c.faint),
        if (withLabel) ...[
          SizedBox(width: open ? 6 : 4),
          Text(
            open ? 'Open' : 'Finished',
            style: context.sans(12, color: open ? c.ink2 : c.faint),
          ),
        ],
      ],
    );
  }
}
