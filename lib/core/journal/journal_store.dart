import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/date_query.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_stats.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/journal/sample_journal.dart';
import 'package:material_ui/material_ui.dart';

/// Days an entry waits in the Trash.
const trashDays = 30;

typedef SearchFilter = ({
  DateTime? from,
  DateTime? to,
  String? tag,
  bool? hasPhotos,
  EntrySource? source,
});

typedef LibraryPhoto = ({Photo photo, Entry entry});

/// Everything the screens show, held in memory. It starts from a sample
/// journal and forgets changes on restart; the real backend will replace it.
class JournalStore extends ChangeNotifier {
  JournalStore({DateTime Function() clock = DateTime.now}) : _clock = clock {
    final sample = SampleJournal(clock());
    _entries = sample.entries;
    _tags = sample.tags;
    _storylines = sample.storylines;
    _jots = sample.jots;
    _apps = sample.apps;
    _tokens = sample.tokens;
    accessLog = sample.accessLog;
    _sort();
  }

  final DateTime Function() _clock;
  late List<Entry> _entries;
  late List<Tag> _tags;
  late List<Storyline> _storylines;
  late List<Jot> _jots;
  late List<ConnectedApp> _apps;
  late List<ApiToken> _tokens;
  late final List<AccessEvent> accessLog;
  int _nextId = 0;

  DateTime get now => _clock();
  DateTime get today => dayOf(now);

  String newId(String kind) => '$kind-new-${_nextId++}';

  void _sort() => _entries.sort((a, b) => b.at.compareTo(a.at));

  // Session and appearance ---------------------------------------------------

  /// Whether someone is signed in. On its own so the router listens to this
  /// and not to every change.
  final session = ValueNotifier(false);
  bool get signedIn => session.value;
  set signedIn(bool value) => session.value = value;

  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode value) {
    _themeMode = value;
    notifyListeners();
  }

  // Entries -------------------------------------------------------------------

  /// Every entry that isn't in the Trash, newest first.
  List<Entry> get entries => [
    for (final e in _entries)
      if (e.deletedAt == null) e,
  ];

  List<Entry> get trash => [
    for (final e in _entries)
      if (e.deletedAt != null) e,
  ]..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

  Entry? entry(String id) {
    for (final e in _entries) {
      if (e.id == id && e.deletedAt == null) return e;
    }
    return null;
  }

  List<Entry> tagged(String tag) => [
    for (final e in entries)
      if (e.hasTag(tag)) e,
  ];

  /// Entries written on today's date in earlier years.
  List<Entry> get onThisDay => [
    for (final e in entries)
      if (e.day.month == today.month &&
          e.day.day == today.day &&
          e.day.year < today.year)
        e,
  ];

  /// Entries by day, oldest first within a day.
  Map<DateTime, List<Entry>> get byDay {
    final out = <DateTime, List<Entry>>{};
    for (final e in entries.reversed) {
      (out[e.day] ??= []).add(e);
    }
    return out;
  }

  JournalStats get stats => JournalStats(entries, today);

  void _replace(String id, Entry Function(Entry e) change) {
    _entries = [for (final e in _entries) e.id == id ? change(e) : e];
    _sort();
    notifyListeners();
  }

  /// Adds a new entry, or saves over one and keeps the version before it.
  void saveEntry(Entry entry) {
    for (final t in entry.tags) {
      if (_tags.every((x) => tagKey(x.name) != tagKey(t))) {
        _tags = [..._tags, Tag(id: newId('tag'), name: t)];
      }
    }
    final before = this.entry(entry.id);
    if (before == null) {
      _entries = [..._entries, entry];
      _sort();
      notifyListeners();
      return;
    }
    final changed =
        before.title != entry.title ||
        before.body != entry.body ||
        before.tags.join('\n') != entry.tags.join('\n');
    _replace(
      entry.id,
      (_) => changed
          ? entry.copyWith(
              revisions: [
                _revisionOf(before, EntrySource.app),
                ...entry.revisions,
              ],
            )
          : entry,
    );
  }

  Revision _revisionOf(Entry e, EntrySource by) => Revision(
    id: newId('rev'),
    at: now,
    title: e.title,
    body: e.body,
    tags: e.tags,
    replacedBy: by,
  );

  void restoreRevision(String entryId, String revisionId) =>
      _replace(entryId, (e) {
        final r = e.revisions.firstWhere((r) => r.id == revisionId);
        return e.copyWith(
          title: () => r.title,
          body: r.body,
          tags: r.tags,
          revisions: [_revisionOf(e, EntrySource.app), ...e.revisions],
        );
      });

  void setMood(String id, Mood? mood) =>
      _replace(id, (e) => e.copyWith(mood: () => mood));

  void moveToTrash(String id) => _replace(
    id,
    (e) => e.copyWith(
      deletedAt: () => now,
      shares: [for (final s in e.shares) s.copyWith(on: false)],
    ),
  );

  void restoreEntry(String id) =>
      _replace(id, (e) => e.copyWith(deletedAt: () => null));

  // Sharing -------------------------------------------------------------------

  void addShare(String entryId, ShareLink link) =>
      _replace(entryId, (e) => e.copyWith(shares: [link, ...e.shares]));

  void updateShare(String entryId, ShareLink link) => _replace(
    entryId,
    (e) => e.copyWith(
      shares: [for (final s in e.shares) s.id == link.id ? link : s],
    ),
  );

  void deleteShare(String entryId, String linkId) => _replace(
    entryId,
    (e) => e.copyWith(
      shares: [
        for (final s in e.shares)
          if (s.id != linkId) s,
      ],
    ),
  );

  // Search ---------------------------------------------------------------------

  List<Entry> search({
    required List<String> words,
    DateMatch? date,
    required SearchFilter filter,
  }) => [
    for (final e in entries)
      if ((date == null || date.contains(e.day)) &&
          (filter.from == null || !e.day.isBefore(filter.from!)) &&
          (filter.to == null || !e.day.isAfter(filter.to!)) &&
          (filter.tag == null || e.hasTag(filter.tag!)) &&
          (filter.hasPhotos == null ||
              e.photos.isNotEmpty == filter.hasPhotos) &&
          (filter.source == null || e.source == filter.source) &&
          words.every(
            '${e.title ?? ''} ${plainText(e.body)} ${e.tags.join(' ')}'
                .toLowerCase()
                .contains,
          ))
        e,
  ];

  // Photos ---------------------------------------------------------------------

  List<LibraryPhoto> get library => [
    for (final e in entries)
      for (final p in e.photos) (photo: p, entry: e),
  ];

  // Tags and people --------------------------------------------------------------

  /// By name.
  List<Tag> get tags =>
      [..._tags]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Most written about first.
  List<Tag> get people {
    final counts = {
      for (final t in _tags)
        if (t.person) t: tagged(t.name).length,
    };
    return counts.keys.toList()..sort(
      (a, b) => counts[a] == counts[b]
          ? a.name.compareTo(b.name)
          : counts[b]! - counts[a]!,
    );
  }

  Tag? tag(String id) {
    for (final t in _tags) {
      if (t.id == id) return t;
    }
    return null;
  }

  Tag? personNamed(String name) {
    for (final t in _tags) {
      if (t.person && tagKey(t.name) == tagKey(name)) return t;
    }
    return null;
  }

  List<Tag> peopleIn(Entry e) => [for (final t in e.tags) ?personNamed(t)];

  /// People who share the most entries with [person], most first.
  List<Tag> oftenWith(Tag person, {int limit = 4}) {
    final counts = <Tag, int>{};
    for (final e in tagged(person.name)) {
      for (final p in peopleIn(e)) {
        if (p.id != person.id) counts[p] = (counts[p] ?? 0) + 1;
      }
    }
    final out = counts.keys.toList()..sort((a, b) => counts[b]! - counts[a]!);
    return out.take(limit).toList();
  }

  void _replaceTag(String id, Tag Function(Tag t) change) {
    _tags = [for (final t in _tags) t.id == id ? change(t) : t];
    notifyListeners();
  }

  void setPerson(String id, {required bool person}) => _replaceTag(
    id,
    (t) => Tag(
      id: t.id,
      name: t.name,
      person: person,
      about: t.about,
      aboutAt: t.aboutAt,
      lately: t.lately,
      latelyAt: t.latelyAt,
    ),
  );

  void saveAbout(String id, String text) => _replaceTag(
    id,
    (t) => Tag(
      id: t.id,
      name: t.name,
      person: t.person,
      about: text.isEmpty ? null : text,
      aboutAt: text.isEmpty ? null : now,
      lately: t.lately,
      latelyAt: t.latelyAt,
    ),
  );

  void saveLately(String id, String text) => _replaceTag(
    id,
    (t) => Tag(
      id: t.id,
      name: t.name,
      person: t.person,
      about: t.about,
      aboutAt: t.aboutAt,
      lately: text.isEmpty ? null : text,
      latelyAt: text.isEmpty ? null : now,
    ),
  );

  /// Renames a tag everywhere. Taking another tag's name merges the two.
  void renameTag(String id, String to) {
    final name = cleanTagName(to);
    final t = tag(id);
    if (t == null || name.isEmpty) return;
    for (final other in _tags) {
      if (other.id != id && tagKey(other.name) == tagKey(name)) {
        return mergeTag(id, other.id);
      }
    }
    _retag(t.name, name);
    _replaceTag(
      id,
      (t) => Tag(
        id: t.id,
        name: name,
        person: t.person,
        about: t.about,
        aboutAt: t.aboutAt,
        lately: t.lately,
        latelyAt: t.latelyAt,
      ),
    );
  }

  void mergeTag(String id, String intoId) {
    final from = tag(id);
    final into = tag(intoId);
    if (from == null || into == null) return;
    _retag(from.name, into.name);
    _tags = [
      for (final t in _tags)
        if (t.id != id) t,
    ];
    notifyListeners();
  }

  void deleteTag(String id) {
    final t = tag(id);
    if (t == null) return;
    _retag(t.name, null);
    _tags = [
      for (final x in _tags)
        if (x.id != id) x,
    ];
    notifyListeners();
  }

  void _retag(String from, String? to) {
    _entries = [
      for (final e in _entries)
        e.hasTag(from)
            ? e.copyWith(
                tags: uniqueTags([
                  for (final t in e.tags)
                    if (tagKey(t) != tagKey(from)) t else ?to,
                ]),
              )
            : e,
    ];
  }

  // Storylines ------------------------------------------------------------------

  List<Storyline> get storylines => _storylines;

  Storyline? storyline(String id) {
    for (final s in _storylines) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Oldest first, so a storyline reads from its start.
  List<Entry> entriesIn(Storyline s) => [
    for (final e in entries.reversed)
      if (s.entryIds.contains(e.id)) e,
  ];

  List<Storyline> storylinesOf(Iterable<Entry> entries) {
    final ids = {for (final e in entries) e.id};
    return [
      for (final s in _storylines)
        if (s.entryIds.any(ids.contains)) s,
    ];
  }

  void saveStoryline(Storyline line) {
    _storylines = [for (final s in _storylines) s.id == line.id ? line : s];
    notifyListeners();
  }

  void deleteStoryline(String id) {
    _storylines = [
      for (final s in _storylines)
        if (s.id != id) s,
    ];
    notifyListeners();
  }

  // Jots -----------------------------------------------------------------------

  /// Today's notes, newest first.
  List<Jot> get jots => [
    for (final j in _jots.reversed)
      if (dayOf(j.at) == today) j,
  ];

  Jot addJot(String body) {
    final jot = Jot(id: newId('jot'), body: body, at: now);
    _jots = [..._jots, jot];
    notifyListeners();
    return jot;
  }

  void deleteJot(String id) {
    _jots = [
      for (final j in _jots)
        if (j.id != id) j,
    ];
    notifyListeners();
  }

  // Connections ------------------------------------------------------------------

  List<ConnectedApp> get apps => _apps;
  List<ApiToken> get tokens => _tokens;

  void disconnectApp(String id) {
    _apps = [
      for (final a in _apps)
        if (a.id != id) a,
    ];
    notifyListeners();
  }

  void addToken(String name) {
    _tokens = [
      ..._tokens,
      ApiToken(
        id: newId('token'),
        name: name.trim().isEmpty ? 'Token' : name.trim(),
        prefix: 'dl_sample',
        createdAt: now,
      ),
    ];
    notifyListeners();
  }

  void revokeToken(String id) {
    _tokens = [
      for (final t in _tokens)
        if (t.id != id) t,
    ];
    notifyListeners();
  }
}

/// Hands the store to the screens and rebuilds them when it changes.
class JournalScope extends InheritedNotifier<JournalStore> {
  const JournalScope({
    super.key,
    required JournalStore store,
    required super.child,
  }) : super(notifier: store);

  static JournalStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JournalScope>()!.notifier!;
}

extension JournalContext on BuildContext {
  JournalStore get journal => JournalScope.of(this);
}
