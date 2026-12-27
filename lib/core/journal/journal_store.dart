import 'dart:async';
import 'dart:io';

import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/format/ulid.dart';
import 'package:driftlogapp/core/journal/date_query.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_data.dart';
import 'package:driftlogapp/core/journal/journal_stats.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/journal/sample_journal.dart';
import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:flutter/foundation.dart';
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

/// Everything the screens show, held in memory. They read it directly, and it
/// changes at once when they ask.
///
/// Connected, it holds a copy of the journal on the server and passes every
/// change on to its [JournalBackend]. On its own it's a sample journal that
/// forgets changes on restart.
class JournalStore extends ChangeNotifier {
  JournalStore({this._clock = DateTime.now}) : _backend = null {
    final sample = SampleJournal(_clock());
    _entries = sample.entries;
    _tags = sample.tags;
    _storylines = sample.storylines;
    _jots = sample.jots;
    _apps = sample.apps;
    _tokens = sample.tokens;
    _sort();
  }

  JournalStore.connected(
    JournalBackend this._backend, {
    this._clock = DateTime.now,
  });

  final DateTime Function() _clock;
  final JournalBackend? _backend;
  List<Entry> _entries = const [];
  List<Tag> _tags = const [];
  List<Storyline> _storylines = const [];
  List<Jot> _jots = const [];
  List<ConnectedApp> _apps = const [];
  List<ApiToken> _tokens = const [];
  Duration? _offset;
  String? _mcpUrl;

  /// Tags made here that the server hasn't given an id yet.
  final _localTags = <String>{};

  /// How far the journal's zone is from UTC.
  Duration get _zoneOffset => _offset ?? _clock().timeZoneOffset;

  /// The time in the journal's zone, whatever zone the phone is in.
  DateTime get now {
    if (_backend == null) return _clock();
    final t = _clock().toUtc().add(_zoneOffset);
    // Whole seconds, which is all the server keeps.
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  DateTime get today => dayOf(now);

  void _sort() => _entries.sort((a, b) => b.at.compareTo(a.at));

  /// Goes up with every change.
  int get version => _version;
  int _version = 0;

  @override
  void notifyListeners() {
    _version++;
    super.notifyListeners();
  }

  void _send(Map<String, Object?> change) => _backend?.send(change);

  // The server's side -----------------------------------------------------------

  /// False for the sample journal.
  bool get connected => _backend != null;

  static final _always = ValueNotifier<SyncStatus>((
    loaded: true,
    offline: false,
    unsent: 0,
  ));
  ValueListenable<SyncStatus> get status => _backend?.status ?? _always;

  /// Where this journal's web app is.
  String get origin => _backend?.origin ?? 'https://driftlog.example';
  String get mcpUrl => _mcpUrl ?? '$origin/api/mcp';

  final _problems = StreamController<String>();

  /// Things that went wrong in the background, to tell the person about. They
  /// wait here until the app is there to show them.
  Stream<String> get problems => _problems.stream;
  void report(String problem) => _problems.add(problem);

  Future<void> refresh() async => _backend?.refresh();

  JournalData get data => JournalData(
    entries: _entries,
    tags: _tags,
    storylines: _storylines,
    jots: _jots,
    apps: _apps,
    tokens: _tokens,
    offset: _offset,
    mcpUrl: _mcpUrl,
  );

  /// Takes over a whole journal.
  void apply(JournalData data) {
    _entries = [...data.entries];
    _tags = data.tags;
    _storylines = data.storylines;
    _jots = data.jots;
    _apps = data.apps;
    _tokens = data.tokens;
    _offset = data.offset;
    _mcpUrl = data.mcpUrl;
    _localTags.clear();
    _sort();
    notifyListeners();
  }

  /// The server has this entry now. [tags] are as it spells them, or null
  /// when they have changed here again since.
  void entrySaved(
    String id, {
    required String updatedAt,
    required List<String>? tags,
  }) => _replace(id, (e) => e.copyWith(updatedAt: updatedAt, tags: tags));

  /// The server has this photo now, under [photoId].
  void photoUploaded(String entryId, String id, String photoId) => _replace(
    entryId,
    (e) => e.copyWith(
      photos: [
        for (final p in e.photos)
          if (p.id != id)
            p
          else if (e.photos.every((x) => x.id != photoId))
            Photo(
              id: photoId,
              caption: p.caption,
              width: p.width,
              height: p.height,
            ),
      ],
    ),
  );

  // Session and appearance ---------------------------------------------------

  /// Whether someone is signed in. On its own so the router listens to this
  /// and not to every change.
  final session = ValueNotifier(false);
  bool get signedIn => session.value;
  set signedIn(bool value) => session.value = value;

  /// Throws a [JournalProblem] when it doesn't work. The sample journal
  /// opens for anyone.
  Future<void> signIn(
    String email,
    String password, {
    required bool create,
  }) async {
    if (_backend case final backend?) {
      await backend.signIn(email, password, create: create);
    } else {
      signedIn = true;
    }
  }

  Future<void> signOut() async {
    if (_backend case final backend?) {
      await backend.signOut();
    } else {
      signedIn = false;
    }
  }

  @override
  void dispose() {
    session.dispose();
    unawaited(_problems.close());
    super.dispose();
  }

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode value) {
    _themeMode = value;
    _backend?.keepTheme(value.name);
    notifyListeners();
  }

  /// Picks up the theme kept from an earlier run.
  void useTheme(String name) {
    _themeMode = ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;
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
  /// Photos are looked after by [addPhoto] and [removePhoto].
  void saveEntry(Entry entry) {
    for (final t in entry.tags) {
      if (_tags.every((x) => tagKey(x.name) != tagKey(t))) {
        final tag = Tag(id: ulid(), name: t);
        _localTags.add(tag.id);
        _tags = [..._tags, tag];
      }
    }
    final before = this.entry(entry.id);
    if (before != null &&
        before.title == entry.title &&
        before.body == entry.body &&
        before.at == entry.at &&
        listEquals(before.tags, entry.tags)) {
      return;
    }
    _send({
      'op': 'saveEntry',
      'id': entry.id,
      'title': entry.title,
      'body': entry.body,
      'tags': entry.tags,
      'zone': ?entry.zone,
      if (before?.at != entry.at) 'at': wallClock(entry.at),
      'base': ?entry.updatedAt,
    });
    if (before == null) {
      _entries = [..._entries, entry];
      _sort();
      notifyListeners();
      return;
    }
    _replace(
      entry.id,
      (e) => e.copyWith(
        at: entry.at,
        title: () => entry.title,
        body: entry.body,
        tags: entry.tags,
        source: EntrySource.app,
        client: () => null,
        undo: () => null,
        revisions: _withVersion(before),
      ),
    );
  }

  /// The sample journal's history with [e] added, unless this is still the
  /// same sitting. The server keeps the real one.
  List<Revision> _withVersion(Entry e, {bool always = false}) {
    if (connected) return const [];
    final last = e.revisions.firstOrNull;
    final sameSitting =
        last != null &&
        last.replacedBy == EntrySource.app &&
        now.difference(last.at).abs() < const Duration(minutes: 10);
    if (sameSitting && !always) return e.revisions;
    return [
      Revision(
        id: ulid(),
        at: now,
        title: e.title,
        body: e.body,
        tags: e.tags,
        replacedBy: EntrySource.app,
      ),
      ...e.revisions,
    ];
  }

  /// Puts an entry back the way it was when [before] was read.
  void revertEntry(Entry before) {
    final now = entry(before.id);
    if (now == null) return;
    for (final p in now.photos) {
      if (before.photos.every((x) => x.id != p.id)) {
        removePhoto(before.id, p.id);
      }
    }
    final missing = [
      for (final p in before.photos)
        if (!p.uploading && now.photos.every((x) => x.id != p.id)) p,
    ];
    for (final p in missing) {
      _send({'op': 'attachPhoto', 'entryId': before.id, 'photoId': p.id});
    }
    if (missing.isNotEmpty) {
      _replace(before.id, (e) => e.copyWith(photos: [...e.photos, ...missing]));
    }
    saveEntry(before.copyWith(updatedAt: now.updatedAt));
  }

  /// The earlier versions of an entry, newest first.
  Future<List<Revision>> revisions(String entryId) async =>
      await _backend?.revisions(entryId) ??
      entry(entryId)?.revisions ??
      const [];

  /// Throws a [JournalProblem] when it doesn't work.
  Future<void> restoreRevision(String entryId, String revisionId) async {
    if (_backend case final backend?) {
      await backend.ask({'op': 'restoreRevision', 'id': revisionId});
      return;
    }
    _replace(entryId, (e) {
      final r = e.revisions.firstWhere((r) => r.id == revisionId);
      return e.copyWith(
        title: () => r.title,
        body: r.body,
        tags: r.tags,
        revisions: _withVersion(e, always: true),
      );
    });
  }

  void setMood(String id, Mood? mood) {
    _send({'op': 'setMood', 'id': id, 'mood': mood?.label});
    _replace(id, (e) => e.copyWith(mood: () => mood));
  }

  void moveToTrash(String id) {
    _send({'op': 'trashEntry', 'id': id});
    _replace(
      id,
      (e) => e.copyWith(
        deletedAt: () => now,
        shares: [for (final s in e.shares) s.copyWith(on: false)],
      ),
    );
  }

  void restoreEntry(String id) {
    _send({'op': 'restoreEntry', 'id': id});
    _replace(id, (e) => e.copyWith(deletedAt: () => null));
  }

  // Sharing -------------------------------------------------------------------

  /// Makes a link that works for [days], or until it's turned off. Throws a
  /// [JournalProblem] when it doesn't work. Returns its id.
  Future<String> addShare(
    String entryId, {
    required String label,
    required int? days,
    bool photos = false,
    bool mood = false,
    bool tags = false,
    bool people = false,
  }) async {
    final ShareLink link;
    if (_backend case final backend?) {
      final made = await backend.ask({
        'op': 'addShare',
        'entryId': entryId,
        'label': label,
        'days': days,
        'photos': photos,
        'mood': mood,
        'tags': tags,
        'people': people,
      });
      link = shareFromJson(made! as Map<String, Object?>, origin);
    } else {
      final id = ulid();
      link = ShareLink(
        id: id,
        url: '$origin/s/$id',
        label: label,
        expiresAt: days == null ? null : now.add(Duration(days: days)),
        photos: photos,
        mood: mood,
        tags: tags,
        people: people,
      );
    }
    // Asking also fetched the journal, so the link may be here already.
    if (entry(entryId)?.shares.every((s) => s.id != link.id) ?? false) {
      _replace(entryId, (e) => e.copyWith(shares: [link, ...e.shares]));
    }
    return link.id;
  }

  void updateShare(String entryId, ShareLink link) {
    final before = entry(entryId)?.shares
        .where((s) => s.id == link.id)
        .firstOrNull;
    if (before == null) return;
    _send({
      'op': 'updateShare',
      'id': link.id,
      if (link.on != before.on) 'on': link.on,
      if (link.photos != before.photos) 'photos': link.photos,
      if (link.mood != before.mood) 'mood': link.mood,
      if (link.tags != before.tags) 'tags': link.tags,
      if (link.people != before.people) 'people': link.people,
    });
    _replace(
      entryId,
      (e) => e.copyWith(
        shares: [for (final s in e.shares) s.id == link.id ? link : s],
      ),
    );
  }

  void deleteShare(String entryId, String linkId) {
    _send({'op': 'deleteShare', 'id': linkId});
    _replace(
      entryId,
      (e) => e.copyWith(
        shares: [
          for (final s in e.shares)
            if (s.id != linkId) s,
        ],
      ),
    );
  }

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

  /// Shrinks a picture and puts it on an entry, which must be saved already.
  /// Throws when [original] isn't a picture.
  Future<void> addPhoto(String entryId, Uint8List original) async {
    final ready = await preparePhoto(original, offset: _zoneOffset);
    final id = ulid();
    if (_backend == null) {
      _samplePhotos[id] = ready.display;
    } else {
      await _backend.uploadPhoto(entryId, id, ready);
    }
    _replace(
      entryId,
      (e) => e.copyWith(
        photos: [
          ...e.photos,
          Photo(
            id: id,
            width: ready.width,
            height: ready.height,
            uploading: connected,
          ),
        ],
      ),
    );
  }

  void removePhoto(String entryId, String photoId) {
    final photo = entry(entryId)?.photos
        .where((p) => p.id == photoId)
        .firstOrNull;
    if (photo == null) return;
    if (photo.uploading) {
      _backend?.cancelUpload(entryId, photoId);
    } else {
      _send({'op': 'removePhoto', 'entryId': entryId, 'photoId': photoId});
    }
    _replace(
      entryId,
      (e) => e.copyWith(
        photos: [
          for (final p in e.photos)
            if (p.id != photoId) p,
        ],
      ),
    );
  }

  final _samplePhotos = <String, Uint8List>{};

  /// The file behind a photo.
  Future<Uint8List> photoBytes(String id, {required bool thumb}) async =>
      await _backend?.photo(id, thumb: thumb) ?? _samplePhotos[id]!;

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

  /// How the server knows a tag: by its id, or by name until it has one.
  String? _tagRef(String id) => _localTags.contains(id) ? tag(id)?.name : id;

  void setPerson(String id, {required bool person}) {
    _send({'op': 'setPerson', 'tag': _tagRef(id), 'person': person});
    _replaceTag(id, (t) => t.copyWith(person: person));
  }

  ({String? text, DateTime? at}) _note(String text) =>
      text.isEmpty ? (text: null, at: null) : (text: text, at: now);

  void saveAbout(String id, String text) {
    _send({'op': 'setPerson', 'tag': _tagRef(id), 'about': text});
    _replaceTag(id, (t) => t.copyWith(about: () => _note(text)));
  }

  void saveLately(String id, String text) {
    _send({'op': 'setPerson', 'tag': _tagRef(id), 'lately': text});
    _replaceTag(id, (t) => t.copyWith(lately: () => _note(text)));
  }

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
    _send({'op': 'renameTag', 'tag': _tagRef(id), 'name': name});
    _retag(t.name, name);
    _replaceTag(id, (t) => t.copyWith(name: name));
  }

  void mergeTag(String id, String intoId) {
    final from = tag(id);
    final into = tag(intoId);
    if (from == null || into == null) return;
    _send({'op': 'mergeTag', 'tag': _tagRef(id), 'into': _tagRef(intoId)});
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
    _send({'op': 'deleteTag', 'tag': _tagRef(id)});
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
    _send({
      'op': 'saveStoryline',
      'id': line.id,
      'name': line.name,
      'summary': line.summary,
      'open': line.open,
    });
    _storylines = [for (final s in _storylines) s.id == line.id ? line : s];
    notifyListeners();
  }

  void deleteStoryline(String id) {
    _send({'op': 'deleteStoryline', 'id': id});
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
    final jot = Jot(id: ulid(), body: body, at: now);
    _send({
      'op': 'addJot',
      'id': jot.id,
      'body': body,
      'at': _clock().toUtc().toIso8601String(),
    });
    _jots = [..._jots, jot];
    notifyListeners();
    return jot;
  }

  void deleteJot(String id) {
    _send({'op': 'deleteJot', 'id': id});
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
    _send({'op': 'disconnectApp', 'id': id});
    _apps = [
      for (final a in _apps)
        if (a.id != id) a,
    ];
    notifyListeners();
  }

  /// Makes a token and returns it. It can't be read again later. Throws a
  /// [JournalProblem] when it doesn't work.
  Future<String> addToken(String name) async {
    if (_backend case final backend?) {
      final made = await backend.ask({'op': 'addToken', 'name': name});
      return (made! as Map<String, Object?>)['token']! as String;
    }
    _tokens = [
      ..._tokens,
      ApiToken(
        id: ulid(),
        name: name.trim().isEmpty ? 'Token' : name.trim(),
        prefix: 'dl_sample',
        createdAt: now,
      ),
    ];
    notifyListeners();
    return 'dl_sample_token_that_opens_nothing';
  }

  void revokeToken(String id) {
    _send({'op': 'revokeToken', 'id': id});
    _tokens = [
      for (final t in _tokens)
        if (t.id != id) t,
    ];
    notifyListeners();
  }

  // Settings --------------------------------------------------------------------

  /// Backups and the access log. Throws a [JournalProblem] when offline.
  Future<SettingsInfo> settings() async =>
      await _backend?.settings() ?? SampleJournal(now).settings;

  Future<void> runRestoreTest() async =>
      _backend?.ask({'op': 'runRestoreTest'});

  /// The whole journal in a zip file.
  Future<File> export() async =>
      await _backend?.export() ??
      (throw const JournalProblem('This is a sample journal.'));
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
