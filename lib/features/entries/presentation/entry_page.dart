import 'dart:async';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/markdown_view.dart';
import 'package:driftlogapp/core/widgets/motion.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:driftlogapp/core/widgets/photo_image.dart';
import 'package:driftlogapp/core/widgets/photo_viewer.dart';
import 'package:driftlogapp/core/widgets/press.dart';
import 'package:driftlogapp/core/widgets/special_marks.dart';
import 'package:driftlogapp/core/widgets/thread_links.dart';
import 'package:driftlogapp/features/entries/presentation/envelope_opening.dart';
import 'package:driftlogapp/features/entries/presentation/mood_picker.dart';
import 'package:driftlogapp/features/entries/presentation/share_sheet.dart';
import 'package:driftlogapp/features/entries/presentation/typed_title.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One entry. Ordinary entries type out their title, letters open from an
/// envelope, and deep reflections sit on cream paper under a ribbon.
class EntryPage extends StatelessWidget {
  const EntryPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final entry = context.journal.entry(id);
    if (entry == null) {
      return const DriftPage(
        children: [
          EmptyState(
            title: 'This entry isn’t here',
            hint: 'It may be in the Trash.',
          ),
        ],
      );
    }
    if (entry.letter) return _LetterPage(entry);
    if (entry.deep) {
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(extensions: [context.colors.onDeepPaper]),
        child: _DeepPage(entry),
      );
    }
    return _PlainPage(entry);
  }
}

/// Brings a page's parts in one after another: part [i] starts 80 ms after
/// the one before it, all of them after [after].
class _Reveal extends StatelessWidget {
  const _Reveal(this.i, {required this.after, required this.child});

  final int i;
  final Duration after;
  final Widget child;

  @override
  Widget build(BuildContext context) => Rise(
    delay: after + Duration(milliseconds: 80 * i),
    duration: const Duration(milliseconds: 600),
    offset: 10,
    child: child,
  );
}

class _PlainPage extends StatelessWidget {
  const _PlainPage(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final after =
        typingEnds(e.title) +
        Duration(milliseconds: e.title == null ? 120 : 60);
    return _EntryScaffold(
      entry: e,
      children: [
        _UndoBanner(e),
        const SizedBox(height: 12),
        _Reveal(0, after: Duration.zero, child: _When(e)),
        _Reveal(0, after: Duration.zero, child: MoodPicker(e)),
        if (e.title != null)
          TypedTitle(
            e.title!,
            key: ValueKey(e.title),
            style: context.serif(
              28,
              line: 36,
              weight: FontWeight.w500,
              spacing: -0.01,
            ),
          ),
        _Reveal(0, after: after, child: _PhotoStrip(e)),
        const SizedBox(height: 20),
        _Body(e, after: after, from: 1),
        _Reveal(3, after: after, child: _PeopleAndLines(e)),
        _Reveal(3, after: after, child: _Tags(e)),
        _Reveal(4, after: after, child: _Foot(e)),
      ],
    );
  }
}

class _LetterPage extends StatelessWidget {
  const _LetterPage(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    final after = context.reduceMotion
        ? Duration.zero
        : EnvelopeOpening.lettersAt;
    final (:body, :signOff) = splitSignOff(e.body);
    return Stack(
      children: [
        _EntryScaffold(
          entry: e,
          inset: 28,
          wash: c.letterWash,
          children: [
            _UndoBanner(e),
            const SizedBox(height: 8),
            _Reveal(
              0,
              after: after,
              child: Row(
                children: [
                  const Seal(size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'LETTER TO MY SOMEONE',
                    style: context.sans(
                      11,
                      color: c.letterAccent,
                      spacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Reveal(
              1,
              after: after,
              child: _BigTitle(letterHeading(e.title, e.day)),
            ),
            const SizedBox(height: 4),
            _Reveal(1, after: after, child: _When(e)),
            _Reveal(2, after: after, child: const _Rule()),
            _Reveal(2, after: after, child: _PhotoStrip(e)),
            if (e.body.trim().isEmpty)
              _Reveal(3, after: after, child: _Empty(e, 'Empty letter'))
            else ...[
              _Body(e, text: body, after: after, from: 3, lineHeight: 29),
              if (signOff.isNotEmpty)
                _Reveal(
                  8,
                  after: after,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: MarkdownView(
                      signOff,
                      lineHeight: 29,
                      color: c.letterAccent,
                      italic: true,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 40),
            _Reveal(
              5,
              after: after,
              child: const Center(child: Seal(size: 28)),
            ),
            _Reveal(6, after: after, child: _Tags(e)),
            _Reveal(7, after: after, child: _Foot(e)),
          ],
        ),
        const Positioned.fill(child: EnvelopeOpening()),
      ],
    );
  }
}

class _DeepPage extends StatelessWidget {
  const _DeepPage(this.entry);

  final Entry entry;

  static const _after = Duration(milliseconds: 450);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    return Rise(
      duration: const Duration(milliseconds: 520),
      offset: 36,
      child: _EntryScaffold(
        entry: e,
        inset: 32,
        band: c.deepBand,
        ribbon: true,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 40),
            child: _UndoBanner(e),
          ),
          const SizedBox(height: 24),
          _Reveal(
            0,
            after: _after,
            child: Text(
              'DEEP REFLECTION',
              style: context.sans(
                11,
                color: c.deepAccent,
                weight: FontWeight.w500,
                spacing: 0.14,
              ),
            ),
          ),
          if (e.title != null)
            _Reveal(
              1,
              after: _after,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 56),
                child: _BigTitle(e.title!),
              ),
            ),
          const SizedBox(height: 6),
          _Reveal(
            1,
            after: _after,
            child: Padding(
              padding: const EdgeInsets.only(right: 56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_When(e), MoodPicker(e)],
              ),
            ),
          ),
          const _Reveal(2, after: _after, child: _Rule()),
          _Reveal(2, after: _after, child: _PhotoStrip(e)),
          _Body(e, after: _after, from: 2, lineHeight: 30, pulledQuotes: true),
          _Reveal(6, after: _after, child: _PeopleAndLines(e)),
          _Reveal(6, after: _after, child: _Tags(e, ruled: true)),
          _Reveal(7, after: _after, child: _Foot(e)),
        ],
      ),
    );
  }
}

/// The header and scrolling column every kind of entry shares.
class _EntryScaffold extends StatelessWidget {
  const _EntryScaffold({
    required this.entry,
    this.inset = 24,
    this.wash,
    this.band,
    this.ribbon = false,
    required this.children,
  });

  final Entry entry;
  final double inset;

  /// A colour that fades out from the top of the page.
  final Color? wash;

  /// A solid colour behind the header and status bar.
  final Color? band;
  final bool ribbon;
  final List<Widget> children;

  Future<void> _delete(BuildContext context) async {
    final store = context.journal;
    final yes = await confirm(
      context,
      'Move this entry to the Trash? You can restore it for $trashDays days.',
      action: 'Move to Trash',
      danger: true,
    );
    if (!yes || !context.mounted) return;
    goBack(context);
    store.moveToTrash(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = sideInset(context, inset);
    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: c.paper,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: wash == null
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [wash!, wash!.withValues(alpha: 0)],
                    stops: [0, 320 / MediaQuery.sizeOf(context).height],
                  ),
          ),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: band,
                  border: band == null
                      ? null
                      : Border(bottom: BorderSide(color: c.line)),
                ),
                child: SafeArea(
                  bottom: false,
                  child: PageHeader(
                    actions: [
                      TextAction(
                        'Edit',
                        size: 15,
                        color: c.ink,
                        weight: FontWeight.w500,
                        padding: const EdgeInsets.all(12),
                        onTap: () => context.push(Routes.editEntry(entry.id)),
                      ),
                      MoreMenu(
                        actions: [
                          menuAction(
                            'Version history',
                            () => context.push(Routes.history(entry.id)),
                          ),
                          menuAction(
                            'Share',
                            () => showShareSheet(context, entry.id),
                          ),
                          menuAction(
                            'Delete',
                            () => _delete(context),
                            danger: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          side,
                          0,
                          side,
                          80 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                      if (ribbon)
                        Positioned(
                          top: 0,
                          right: sideInset(context, 30),
                          child: const _PageRibbon(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ribbon on a deep reflection's page, dropping from under the band.
class _PageRibbon extends StatefulWidget {
  const _PageRibbon();

  @override
  State<_PageRibbon> createState() => _PageRibbonState();
}

class _PageRibbonState extends State<_PageRibbon>
    with SingleTickerProviderStateMixin {
  late final _at = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  Timer? _wait;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _at.value = 1;
    } else {
      _wait ??= Timer(const Duration(milliseconds: 380), _at.forward);
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _at.dispose();
    super.dispose();
  }

  static final _drop = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.06,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 70,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0), weight: 30),
  ]);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _at,
    child: const Ribbon(width: 18, height: 124),
    builder: (context, child) => Transform(
      alignment: Alignment.topCenter,
      transform: Matrix4.diagonal3Values(1, _drop.evaluate(_at), 1),
      child: child,
    ),
  );
}

class _BigTitle extends StatelessWidget {
  const _BigTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: context.serif(
        30,
        line: 38,
        weight: FontWeight.w500,
        spacing: -0.01,
      ),
    ),
  );
}

class _When extends StatelessWidget {
  const _When(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) => Text(
    [longDay(entry.day), clockTime(entry.at), ?entry.via].join(' · '),
    style: context.sans(13, color: context.colors.faint),
  );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 45, thickness: 1, color: context.colors.line);
}

class _Empty extends StatelessWidget {
  const _Empty(this.entry, this.text);

  final Entry entry;
  final String text;

  @override
  Widget build(BuildContext context) => entry.photos.isNotEmpty
      ? const SizedBox.shrink()
      : Text(
          text,
          style: context.serif(16, color: context.colors.faint, italic: true),
        );
}

void _openPhoto(BuildContext context, Entry entry, Photo photo) =>
    showPhotoViewer(context, start: entry.photos.indexOf(photo), [
      for (final p in entry.photos) (photo: p, note: null, onOpen: null),
    ]);

/// Photos that aren't placed in the text, in a row that scrolls sideways.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final inline = inlinePhotoIds(entry.body);
    final strip = [
      for (final p in entry.photos)
        if (!inline.contains(p.id)) p,
    ];
    if (strip.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 160,
      margin: const EdgeInsets.only(top: 20),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: strip.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final p = strip[i];
          return Press(
            label: p.caption == null ? 'Open photo' : 'Photo: ${p.caption}',
            onTap: () => _openPhoto(context, entry, p),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: (160 * p.aspectRatio).clamp(90, 280),
                child: PhotoImage(p, full: true),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(
    this.entry, {
    this.text,
    required this.after,
    required this.from,
    this.lineHeight = 28,
    this.pulledQuotes = false,
  });

  final Entry entry;

  /// The part of the entry to show, when it isn't all of it.
  final String? text;
  final Duration after;

  /// The place of the first paragraph in the page's reveal.
  final int from;
  final double lineHeight;
  final bool pulledQuotes;

  @override
  Widget build(BuildContext context) {
    if (entry.body.trim().isEmpty) {
      return _Reveal(from, after: after, child: _Empty(entry, 'Empty entry'));
    }
    return MarkdownView(
      text ?? entry.body,
      photos: entry.photos,
      onPhoto: (p) => _openPhoto(context, entry, p),
      lineHeight: lineHeight,
      pulledQuotes: pulledQuotes,
      wrapBlock: (i, block) =>
          _Reveal(from + i.clamp(0, 5), after: after, child: block),
    );
  }
}

class _PeopleAndLines extends StatelessWidget {
  const _PeopleAndLines(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final store = context.journal;
    final people = store.peopleIn(entry);
    final lines = store.storylinesOf([entry]);
    if (people.isEmpty && lines.isEmpty) return const SizedBox.shrink();
    final label = context.sans(12, color: context.colors.faint);
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Table(
        columnWidths: const {
          0: IntrinsicColumnWidth(),
          1: FixedColumnWidth(16),
          2: FlexColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          if (people.isNotEmpty)
            TableRow(
              children: [
                Text('People', style: label),
                const SizedBox.shrink(),
                PeopleLinks(people),
              ],
            ),
          if (lines.isNotEmpty)
            TableRow(
              children: [
                Text('Part of', style: label),
                const SizedBox.shrink(),
                StorylineLinks(lines),
              ],
            ),
        ],
      ),
    );
  }
}

class _Tags extends StatelessWidget {
  const _Tags(this.entry, {this.ruled = false});

  final Entry entry;
  final bool ruled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.journal;
    // A letter lists people among its tags, as it has no People row.
    final tags = [
      for (final t in entry.tags)
        if (entry.letter || store.personNamed(t) == null) t,
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: EdgeInsets.only(top: ruled ? 18 : 0),
      decoration: ruled
          ? BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            )
          : null,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in tags)
            TagChip(
              t,
              background: isLetter([t])
                  ? c.letterChipBg
                  : isDeep([t])
                  ? c.deepChipAccentBg
                  : null,
              color: isLetter([t])
                  ? c.letterChip
                  : isDeep([t])
                  ? c.deepChipAccent
                  : null,
              onTap: () => context.push(Routes.tagged(t)),
            ),
        ],
      ),
    );
  }
}

/// The word count, and a note when the entry is shared.
class _Foot extends StatelessWidget {
  const _Foot(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final live = entry.shares.where((s) => s.on).length;
    final small = context.sans(12, color: c.faint);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(plural(wordCount(entry.body), 'word', 'words'), style: small),
          if (live > 0) ...[
            Text(' · ', style: small),
            Press(
              onTap: () => showShareSheet(context, entry.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DriftIcon(DriftIcons.link, size: 13, color: c.faint),
                    const SizedBox(width: 6),
                    Text(
                      'Shared · ${plural(live, 'link', 'links')}',
                      style: small.copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: c.chip,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Offers one-tap undo when the latest change came from an AI app or script.
class _UndoBanner extends StatelessWidget {
  const _UndoBanner(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final latest = entry.appChange;
    if (latest == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '${latest.client ?? 'An app'} changed this entry at '
                '${clockTime(latest.at)}.',
                style: context.sans(13),
              ),
            ),
          ),
          TextAction(
            'Undo',
            color: c.ink,
            weight: FontWeight.w500,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            onTap: () => attempt(
              context,
              () =>
                  context.journal.restoreRevision(entry.id, latest.revisionId),
            ),
          ),
        ],
      ),
    );
  }
}
