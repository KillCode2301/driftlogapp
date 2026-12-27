import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:flutter/foundation.dart';

/// Where an entry was written.
enum EntrySource {
  app('Written here', 'app'),
  mcp('From Claude', 'mcp'),
  reflection('From Reflection', 'import:reflection'),
  api('From scripts', 'api');

  const EntrySource(this.filterLabel, this.wire);

  final String filterLabel;

  /// What the server calls it.
  final String wire;
}

/// "via Claude", "from Reflection", or null for one written in the app.
String? sourceLabel(EntrySource source, String? client) => switch (source) {
  EntrySource.app => null,
  EntrySource.reflection => 'from Reflection',
  EntrySource.mcp => 'via ${client ?? 'MCP'}',
  EntrySource.api => 'via ${client ?? 'API'}',
};

@immutable
class Photo {
  const Photo({
    required this.id,
    this.seed,
    this.caption,
    this.width = 4,
    this.height = 3,
    this.uploading = false,
  });

  final String id;

  /// Picks the painted picture that stands in for a photo in the sample
  /// journal. Null for a real one.
  final int? seed;
  final String? caption;
  final int width;
  final int height;

  /// Still on its way to the server, under an id only this phone knows.
  final bool uploading;

  double get aspectRatio => width / height;
}

/// A version of an entry kept from before a change.
@immutable
class Revision {
  const Revision({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.tags,
    required this.replacedBy,
    this.client,
  });

  final String id;
  final DateTime at;
  final String? title;
  final String body;
  final List<String> tags;
  final EntrySource replacedBy;
  final String? client;
}

/// A change an AI app or script made last, which can be undone in one tap.
@immutable
class AppChange {
  const AppChange({required this.revisionId, required this.at, this.client});

  /// The version from before the change.
  final String revisionId;
  final DateTime at;
  final String? client;
}

@immutable
class ShareLink {
  const ShareLink({
    required this.id,
    required this.url,
    this.label = '',
    this.on = true,
    this.expiresAt,
    this.views = 0,
    this.photos = false,
    this.mood = false,
    this.tags = false,
    this.people = false,
  });

  final String id;
  final String url;
  final String label;
  final bool on;
  final DateTime? expiresAt;
  final int views;
  final bool photos;
  final bool mood;
  final bool tags;
  final bool people;

  ShareLink copyWith({
    bool? on,
    bool? photos,
    bool? mood,
    bool? tags,
    bool? people,
  }) => ShareLink(
    id: id,
    url: url,
    label: label,
    on: on ?? this.on,
    expiresAt: expiresAt,
    views: views,
    photos: photos ?? this.photos,
    mood: mood ?? this.mood,
    tags: tags ?? this.tags,
    people: people ?? this.people,
  );
}

@immutable
class Entry {
  const Entry({
    required this.id,
    required this.at,
    this.zone,
    this.title,
    this.body = '',
    this.tags = const [],
    this.mood,
    this.source = EntrySource.app,
    this.client,
    this.photos = const [],
    this.revisions = const [],
    this.shares = const [],
    this.undo,
    this.updatedAt,
    this.deletedAt,
  });

  final String id;

  /// The local time it's about, in [zone].
  final DateTime at;

  /// The time zone it was written in; the journal's own when null.
  final String? zone;
  final String? title;
  final String body;
  final List<String> tags;
  final Mood? mood;
  final EntrySource source;
  final String? client;
  final List<Photo> photos;

  /// Newest first. Only the sample journal keeps them here; the server's are
  /// fetched when the history is opened.
  final List<Revision> revisions;
  final List<ShareLink> shares;
  final AppChange? undo;

  /// The server's mark for the version this one is based on.
  final String? updatedAt;
  final DateTime? deletedAt;

  DateTime get day => dayOf(at);
  String get preview => previewOf(body);
  String? get via => sourceLabel(source, client);

  /// The latest change, when an AI app or script made it.
  AppChange? get appChange {
    if (undo != null) return undo;
    final latest = revisions.firstOrNull;
    if (latest == null || latest.replacedBy == EntrySource.app) return null;
    return AppChange(
      revisionId: latest.id,
      at: latest.at,
      client: latest.client,
    );
  }

  bool get letter => isLetter(tags);
  bool get deep => isDeep(tags);

  bool hasTag(String name) => tags.any((t) => tagKey(t) == tagKey(name));

  /// [title], [mood] and [deletedAt] can be cleared, so they take a function.
  Entry copyWith({
    DateTime? at,
    String? Function()? title,
    String? body,
    List<String>? tags,
    Mood? Function()? mood,
    EntrySource? source,
    String? Function()? client,
    List<Photo>? photos,
    List<Revision>? revisions,
    List<ShareLink>? shares,
    AppChange? Function()? undo,
    String? updatedAt,
    DateTime? Function()? deletedAt,
  }) => Entry(
    id: id,
    at: at ?? this.at,
    zone: zone,
    title: title == null ? this.title : title(),
    body: body ?? this.body,
    tags: tags ?? this.tags,
    mood: mood == null ? this.mood : mood(),
    source: source ?? this.source,
    client: client == null ? this.client : client(),
    photos: photos ?? this.photos,
    revisions: revisions ?? this.revisions,
    shares: shares ?? this.shares,
    undo: undo == null ? this.undo : undo(),
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt == null ? this.deletedAt : deletedAt(),
  );
}

/// A tag. A person is a tag with a page of their own.
@immutable
class Tag {
  const Tag({
    required this.id,
    required this.name,
    this.person = false,
    this.about,
    this.aboutAt,
    this.lately,
    this.latelyAt,
  });

  final String id;
  final String name;
  final bool person;
  final String? about;
  final DateTime? aboutAt;
  final String? lately;
  final DateTime? latelyAt;

  /// [about] and [lately] can be cleared, so they take a function.
  Tag copyWith({
    String? name,
    bool? person,
    ({String? text, DateTime? at}) Function()? about,
    ({String? text, DateTime? at}) Function()? lately,
  }) {
    final a = about?.call() ?? (text: this.about, at: aboutAt);
    final l = lately?.call() ?? (text: this.lately, at: latelyAt);
    return Tag(
      id: id,
      name: name ?? this.name,
      person: person ?? this.person,
      about: a.text,
      aboutAt: a.at,
      lately: l.text,
      latelyAt: l.at,
    );
  }
}

/// A thread that runs through several entries.
@immutable
class Storyline {
  const Storyline({
    required this.id,
    required this.name,
    this.summary = '',
    this.open = true,
    this.entryIds = const {},
  });

  final String id;
  final String name;
  final String summary;
  final bool open;
  final Set<String> entryIds;
}

@immutable
class Jot {
  const Jot({required this.id, required this.body, required this.at});

  final String id;
  final String body;
  final DateTime at;
}

@immutable
class ConnectedApp {
  const ConnectedApp({
    required this.id,
    required this.name,
    required this.lastUsedAt,
  });

  final String id;
  final String name;
  final DateTime lastUsedAt;
}

@immutable
class ApiToken {
  const ApiToken({
    required this.id,
    required this.name,
    required this.prefix,
    required this.createdAt,
    this.lastUsedAt,
  });

  final String id;
  final String name;
  final String prefix;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
}

@immutable
class AccessEvent {
  const AccessEvent({
    required this.kind,
    required this.at,
    this.client,
    this.detail,
  });

  final String kind;
  final DateTime at;
  final String? client;
  final String? detail;
}

/// The last time a backup was loaded and counted.
@immutable
class RestoreTest {
  const RestoreTest({
    required this.ok,
    required this.at,
    this.copyAt,
    this.restored = 0,
    this.inCopy = 0,
    this.live = 0,
    this.error,
  });

  final bool ok;
  final DateTime at;

  /// When the copy it loaded was made.
  final DateTime? copyAt;
  final int restored;
  final int inCopy;
  final int live;
  final String? error;
}

/// The parts of Settings that are asked for when it opens.
@immutable
class SettingsInfo {
  const SettingsInfo({this.backups, this.restoreTest, this.access = const []});

  /// Null when backups aren't set up.
  final ({String? latest, int daily, int monthly})? backups;
  final RestoreTest? restoreTest;
  final List<AccessEvent> access;
}
