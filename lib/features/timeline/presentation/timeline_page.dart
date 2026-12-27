import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/entry_rows.dart';
import 'package:driftlogapp/core/widgets/month_header.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/special_tiles.dart';
import 'package:driftlogapp/features/timeline/presentation/jot_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _pageSize = 30;

/// The home screen: every entry by month, newest first. With a [tag] it shows
/// only the entries that carry it.
class TimelinePage extends StatefulWidget {
  const TimelinePage({super.key, this.tag});

  final String? tag;

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  int _shown = _pageSize;
  bool _jotting = false;

  Future<void> _openJots() async {
    setState(() => _jotting = true);
    final saved = await showJotSheet(context);
    if (!mounted) return;
    setState(() => _jotting = false);
    if (saved) showToast(context, 'Saved for the day’s entry');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.journal;
    final tag = widget.tag;
    final all = tag == null ? store.entries : store.tagged(tag);
    final counts = <DateTime, int>{};
    for (final e in all) {
      counts.update(monthOf(e.day), (n) => n + 1, ifAbsent: () => 1);
    }
    final months = groupByMonth(all.take(_shown).toList(), (e) => e.day);
    final memories = tag == null ? store.onThisDay : const <Entry>[];
    final side = sideInset(context, 24);
    final loaded = store.status.value.loaded;

    return StatusBarStyle(
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  if (tag == null) const _AppHeader() else const PageHeader(),
                  const _SyncNote(),
                  Expanded(
                    child: Rise(
                      child: _Refreshable(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: side),
                            sliver: SliverList.list(
                              children: [
                                if (tag != null)
                                  _TagBanner(tag: tag, count: all.length),
                                if (memories.isNotEmpty) _OnThisDay(memories),
                                if (all.isEmpty && !loaded)
                                  const _FirstLoad()
                                else if (all.isEmpty)
                                  EmptyState(
                                    icon: tag == null
                                        ? DriftIcons.pen
                                        : DriftIcons.tag,
                                    title: tag == null
                                        ? 'Your journal starts here'
                                        : 'No entries with this tag',
                                    hint: tag == null
                                        ? 'Tap Jot to note something about today.'
                                        : 'Entries you tag with it will show up here.',
                                  ),
                              ],
                            ),
                          ),
                          for (final (i, m) in months.indexed)
                            MonthSection(
                              month: m.month,
                              first: i == 0,
                              countLabel: plural(
                                counts[m.month]!,
                                'entry',
                                'entries',
                              ),
                              itemCount: m.items.length,
                              itemBuilder: (_, i) =>
                                  specialTile(m.items[i]) ??
                                  EntryRow(m.items[i]),
                            ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(
                                top: 24,
                                bottom:
                                    112 +
                                    MediaQuery.viewPaddingOf(context).bottom,
                              ),
                              child: all.length <= _shown
                                  ? null
                                  : Center(
                                      child: PillButton.outlined(
                                        'Older entries',
                                        onTap: () =>
                                            setState(() => _shown += _pageSize),
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 20,
              child: Center(
                child: _JotPill(away: _jotting, onTap: _openJots),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The scrolling page. Pulling it down asks the server for what's new.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.slivers});

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    final store = context.journal;
    final c = context.colors;
    if (!store.connected) return CustomScrollView(slivers: slivers);
    return RefreshIndicator(
      color: c.ink,
      backgroundColor: c.card,
      onRefresh: store.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}

/// Says so when the server can't be reached, and what's waiting for it.
class _SyncNote extends StatelessWidget {
  const _SyncNote();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ValueListenableBuilder(
      valueListenable: context.journal.status,
      builder: (context, s, _) => s.offline && s.loaded
          ? Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                color: c.tag,
                padding: EdgeInsets.symmetric(
                  horizontal: sideInset(context, 24),
                  vertical: 7,
                ),
                child: Text(
                  s.unsent == 0
                      ? 'Offline. This is the copy on your phone.'
                      : 'Offline. ${plural(s.unsent, 'change', 'changes')} '
                            'will be sent when you’re connected.',
                  style: context.sans(12, color: c.muted),
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

/// Before the first copy of the journal has arrived.
class _FirstLoad extends StatelessWidget {
  const _FirstLoad();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget bone(double width, double height) => Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: width,
        child: Container(
          height: height,
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: c.tag,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
    return ValueListenableBuilder(
      valueListenable: context.journal.status,
      builder: (context, s, _) => s.offline
          ? Column(
              children: [
                const EmptyState(
                  icon: DriftIcons.history,
                  title: 'Can’t reach your journal',
                  hint: 'Check your connection, then try again.',
                ),
                PillButton.outlined(
                  'Try again',
                  onTap: context.journal.refresh,
                ),
              ],
            )
          : Semantics(
              label: 'Loading your journal',
              child: Column(
                children: [
                  for (var i = 0; i < 5; i++) ...[
                    const SizedBox(height: 18),
                    bone(0.25, 12),
                    bone(0.6, 18),
                    bone(0.95, 14),
                  ],
                ],
              ),
            ),
    );
  }
}

class _AppHeader extends StatelessWidget {
  const _AppHeader();

  Future<void> _signOut(BuildContext context) async {
    final store = context.journal;
    final unsent = store.status.value.unsent;
    if (unsent > 0) {
      final yes = await confirm(
        context,
        '${plural(unsent, 'change hasn’t', 'changes haven’t')} reached your '
        'journal yet. Signing out now loses '
        '${unsent == 1 ? 'it' : 'them'}.',
        action: 'Sign out anyway',
        danger: true,
      );
      if (!yes) return;
    }
    await store.signOut();
  }

  @override
  Widget build(BuildContext context) {
    IconAction link(DriftIcons icon, String label, String to) =>
        IconAction(icon: icon, label: label, onTap: () => context.push(to));
    MenuAction item(String label, String to) =>
        menuAction(label, () => context.push(to));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        sideInset(context, 24),
        12,
        sideInset(context, 12),
        8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Driftlog',
              maxLines: 1,
              style: context.serif(22, weight: FontWeight.w500, spacing: -0.01),
            ),
          ),
          link(DriftIcons.search, 'Search', Routes.search),
          link(DriftIcons.calendar, 'Calendar', Routes.calendar),
          link(DriftIcons.photo, 'Photos', Routes.photos),
          link(DriftIcons.chart, 'Analytics', Routes.analytics),
          MoreMenu(
            actions: [
              item('People', Routes.people),
              item('Storylines', Routes.storylines),
              menuDivider,
              item('MCP connections', Routes.connections),
              item('Tags', Routes.tags),
              item('Trash', Routes.trash),
              item('Settings', Routes.settings),
              menuDivider,
              menuAction('Sign out', () => _signOut(context)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagBanner extends StatelessWidget {
  const _TagBanner({required this.tag, required this.count});

  final String tag;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${plural(count, 'entry', 'entries')} tagged ',
                children: [
                  TextSpan(
                    text: tag,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              style: context.sans(14),
            ),
          ),
          IconAction(
            icon: DriftIcons.close,
            size: 18,
            label: 'Clear tag filter',
            onTap: () => goBack(context),
          ),
        ],
      ),
    );
  }
}

/// Entries written on today's date in earlier years.
class _OnThisDay extends StatelessWidget {
  const _OnThisDay(this.entries);

  final List<Entry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final year = context.journal.today.year;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CapLabel('On this day', size: 12),
          for (final (i, e) in entries.indexed)
            RuledRow(
              vertical: 8,
              last: i == entries.length - 1,
              child: Builder(
                builder: (context) {
                  final ago = Text(
                    '${plural(year - e.day.year, 'year', 'years')} ago',
                    style: context.sans(12, color: c.faint),
                  );
                  final special = specialTile(e, compact: true);
                  if (special != null) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [ago, special],
                    );
                  }
                  return Press.row(
                    onTap: () => context.push(Routes.entry(e.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ago,
                        Text(
                          e.title ??
                              (e.preview.isEmpty ? 'Empty entry' : e.preview),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.serif(15, line: 22),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// The Jot button. It drops out of view while its sheet is up.
class _JotPill extends StatelessWidget {
  const _JotPill({required this.away, required this.onTap});

  final bool away;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Rise(
      delay: const Duration(milliseconds: 120),
      duration: const Duration(milliseconds: 420),
      offset: 12,
      child: AnimatedSlide(
        offset: Offset(0, away ? 1.5 : 0),
        duration: Duration(milliseconds: away ? 240 : 460),
        curve: away ? Curves.easeIn : driftCurve,
        child: AnimatedOpacity(
          opacity: away ? 0 : 1,
          duration: const Duration(milliseconds: 240),
          child: Press(
            scale: 0.96,
            onTap: away ? null : onTap,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: c.ink,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x38000000),
                    blurRadius: 28,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DriftIcon(DriftIcons.pen, size: 18, color: c.paper),
                  const SizedBox(width: 10),
                  Text(
                    'Jot',
                    style: context.sans(
                      15,
                      color: c.paper,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
