import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Underlined names that open each person's page.
class PeopleLinks extends StatelessWidget {
  const PeopleLinks(this.people, {super.key});

  final List<Tag> people;

  @override
  Widget build(BuildContext context) =>
      _Links([for (final p in people) (name: p.name, to: Routes.person(p.id))]);
}

/// Underlined names that open each storyline.
class StorylineLinks extends StatelessWidget {
  const StorylineLinks(this.storylines, {super.key});

  final List<Storyline> storylines;

  @override
  Widget build(BuildContext context) => _Links([
    for (final s in storylines) (name: s.name, to: Routes.storyline(s.id)),
  ]);
}

class _Links extends StatelessWidget {
  const _Links(this.links);

  final List<({String name, String to})> links;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      children: [
        for (final l in links)
          TextAction(
            l.name,
            size: 14,
            color: context.colors.ink,
            underline: true,
            padding: const EdgeInsets.symmetric(vertical: 7),
            onTap: () => context.push(l.to),
          ),
      ],
    );
  }
}
