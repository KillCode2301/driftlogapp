import 'dart:async';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/date_query.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/date_picker.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/month_header.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/special_tiles.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _pageSize = 20;
const SearchFilter _noFilter = (
  from: null,
  to: null,
  tag: null,
  hasPhotos: null,
  source: null,
);

/// Search by words or dates. Results follow the typing.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _box = TextEditingController();
  Timer? _typing;
  String _query = '';
  bool _wordsOnly = false;
  SearchFilter _filter = _noFilter;
  bool _filtersOpen = false;
  int _shown = _pageSize;

  @override
  void dispose() {
    _typing?.cancel();
    _box.dispose();
    super.dispose();
  }

  void _run(String q) => setState(() {
    _query = q;
    _wordsOnly = false;
    _shown = _pageSize;
  });

  void _setFilter(SearchFilter f) => setState(() {
    _filter = f;
    _shown = _pageSize;
  });

  @override
  Widget build(BuildContext context) {
    final store = context.journal;
    final read = parseSearchQuery(_query, store.today);
    final parsed = _wordsOnly ? (words: _query.trim(), date: null) : read;
    final words = parsed.words
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final filtered = _filter != _noFilter;
    final searching = words.isNotEmpty || filtered || parsed.date != null;
    final hits = searching
        ? store.search(words: words, date: parsed.date, filter: _filter)
        : const <Entry>[];
    final counts = <DateTime, int>{};
    for (final e in hits) {
      counts.update(monthOf(e.day), (n) => n + 1, ifAbsent: () => 1);
    }

    return StatusBarStyle(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  sideInset(context, 8),
                  8,
                  sideInset(context, 24),
                  4,
                ),
                child: Row(
                  children: [
                    IconAction(
                      icon: DriftIcons.back,
                      label: 'Back',
                      onTap: () => goBack(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: DriftField(
                        key: const Key('search'),
                        controller: _box,
                        autofocus: true,
                        label: 'Search',
                        hint: 'Words or dates, like 27 Aug',
                        action: TextInputAction.search,
                        onChanged: (q) {
                          _typing?.cancel();
                          _typing = Timer(
                            const Duration(milliseconds: 250),
                            () => _run(q),
                          );
                        },
                        onSubmitted: (q) {
                          _typing?.cancel();
                          _run(q);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sideInset(context, 24),
                      ),
                      sliver: SliverList.list(
                        children: [
                          _filters(context, filtered: filtered),
                          if (read.date != null) _dateNote(parsed, read, words),
                          if (!searching)
                            const EmptyState(
                              compact: true,
                              icon: DriftIcons.search,
                              title: 'Search your journal',
                              hint:
                                  'Type a word or a date, like 27 Aug, Aug 2025 or '
                                  'yesterday. Filters narrow it by tag or photos.',
                            )
                          else if (hits.isEmpty)
                            _nothing(parsed.date, words, filtered: filtered)
                          else
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                plural(hits.length, 'entry', 'entries'),
                                style: context.sans(
                                  12,
                                  color: context.colors.faint,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final (i, m) in groupByMonth(
                      hits.take(_shown).toList(),
                      (e) => e.day,
                    ).indexed)
                      MonthSection(
                        month: m.month,
                        first: i == 0,
                        countLabel: plural(
                          counts[m.month]!,
                          'match',
                          'matches',
                        ),
                        itemCount: m.items.length,
                        itemBuilder: (_, i) => _Hit(m.items[i], words),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: 24,
                          bottom: 48 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        child: hits.length <= _shown
                            ? null
                            : Center(
                                child: PillButton.outlined(
                                  'More results',
                                  onTap: () =>
                                      setState(() => _shown += _pageSize),
                                ),
                              ),
                      ),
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

  Widget _nothing(
    DateMatch? date,
    List<String> words, {
    required bool filtered,
  }) {
    final byDate = date != null && words.isEmpty;
    return EmptyState(
      compact: true,
      icon: DriftIcons.search,
      title: byDate ? 'Nothing written then' : 'Nothing matches',
      hint: byDate
          ? 'No entries on ${date.label.replaceFirst(', every year', ' in any year')}.'
          : filtered
          ? 'Try fewer words, or clear the filters.'
          : 'Try fewer words, or another spelling.',
    );
  }

  /// Says when the search was read as a date, with a way out of it.
  Widget _dateNote(ParsedQuery parsed, ParsedQuery read, List<String> words) {
    final c = context.colors;
    final date = parsed.date;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (date != null)
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              decoration: BoxDecoration(
                color: c.tag,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DriftIcon(DriftIcons.calendar, size: 14, color: c.ink2),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      words.isEmpty
                          ? date.label
                          : '${date.label} · with “${parsed.words}”',
                      style: context.sans(13, color: c.ink2),
                    ),
                  ),
                ],
              ),
            ),
          TextAction(
            date == null
                ? 'Read “${_query.trim()}” as a date'
                : 'Search the words instead',
            color: c.faint,
            onTap: () => setState(() => _wordsOnly = !_wordsOnly),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context, {required bool filtered}) {
    final c = context.colors;
    final store = context.journal;
    final f = _filter;
    Widget labelled(String label, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(label, style: context.sans(14, color: c.faint)),
        ),
        const SizedBox(height: 4),
        field,
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Press(
          onTap: () => setState(() => _filtersOpen = !_filtersOpen),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: _filtersOpen ? 0.25 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: DriftIcon(
                    DriftIcons.forward,
                    size: 14,
                    color: c.faint,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  filtered ? 'Filters (on)' : 'Filters',
                  style: context.sans(13, color: c.faint),
                ),
              ],
            ),
          ),
        ),
        if (_filtersOpen)
          Rise(
            child: Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: c.card,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: labelled(
                          'From',
                          DateField(
                            label: 'From',
                            value: f.from,
                            now: store.now,
                            onChanged: (d) => _setFilter((
                              from: d,
                              to: f.to,
                              tag: f.tag,
                              hasPhotos: f.hasPhotos,
                              source: f.source,
                            )),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: labelled(
                          'To',
                          DateField(
                            label: 'To',
                            value: f.to,
                            now: store.now,
                            onChanged: (d) => _setFilter((
                              from: f.from,
                              to: d,
                              tag: f.tag,
                              hasPhotos: f.hasPhotos,
                              source: f.source,
                            )),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: labelled(
                          'Tag',
                          SelectField<String?>(
                            label: 'Tag',
                            value: f.tag,
                            options: {
                              null: 'Any',
                              for (final t in store.tags) t.name: t.name,
                            },
                            onChanged: (t) => _setFilter((
                              from: f.from,
                              to: f.to,
                              tag: t,
                              hasPhotos: f.hasPhotos,
                              source: f.source,
                            )),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: labelled(
                          'Photos',
                          SelectField<bool?>(
                            label: 'Photos',
                            value: f.hasPhotos,
                            options: const {
                              null: 'Either',
                              true: 'With photos',
                              false: 'Without photos',
                            },
                            onChanged: (p) => _setFilter((
                              from: f.from,
                              to: f.to,
                              tag: f.tag,
                              hasPhotos: p,
                              source: f.source,
                            )),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  labelled(
                    'Written',
                    SelectField<EntrySource?>(
                      label: 'Written',
                      value: f.source,
                      options: {
                        null: 'Anywhere',
                        for (final s in EntrySource.values) s: s.filterLabel,
                      },
                      onChanged: (s) => _setFilter((
                        from: f.from,
                        to: f.to,
                        tag: f.tag,
                        hasPhotos: f.hasPhotos,
                        source: s,
                      )),
                    ),
                  ),
                  if (filtered)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextAction(
                        'Clear filters',
                        size: 14,
                        padding: const EdgeInsets.only(top: 14),
                        onTap: () => _setFilter(_noFilter),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Hit extends StatelessWidget {
  const _Hit(this.entry, this.words);

  final Entry entry;
  final List<String> words;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    final snippet = snippetAround(e.body, words);
    final special = specialTile(
      e,
      more: Highlighted(
        snippet,
        words: words,
        style: context.serif(15, line: 23, color: e.deep ? c.deepInk2 : c.ink2),
      ),
    );
    if (special != null) return special;
    return Press.row(
      onTap: () => context.push(Routes.entry(e.id)),
      child: RuledRow(
        vertical: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [weekdayDay(e.day), ?e.via].join(' · '),
              style: context.sans(13, color: c.faint),
            ),
            if (e.title != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Highlighted(
                  e.title!,
                  words: words,
                  style: context.serif(16, weight: FontWeight.w500),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Highlighted(
                snippet.isEmpty ? 'Empty entry' : snippet,
                words: words,
                style: context.serif(15, line: 23, color: c.ink2),
              ),
            ),
            if (e.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  e.tags.join('  '),
                  style: context.sans(12, color: c.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Text with every one of [words] marked.
class Highlighted extends StatelessWidget {
  const Highlighted(
    this.text, {
    super.key,
    required this.words,
    required this.style,
  });

  final String text;
  final List<String> words;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return Text(text, style: style);
    final c = context.colors;
    final mark = TextStyle(
      color: c.ink,
      backgroundColor: c.chip.withValues(alpha: 0.7),
    );
    final spans = <TextSpan>[];
    text.splitMapJoin(
      RegExp(words.map(RegExp.escape).join('|'), caseSensitive: false),
      onMatch: (m) {
        spans.add(TextSpan(text: m[0], style: mark));
        return '';
      },
      onNonMatch: (s) {
        spans.add(TextSpan(text: s));
        return '';
      },
    );
    return Text.rich(TextSpan(children: spans), style: style);
  }
}
