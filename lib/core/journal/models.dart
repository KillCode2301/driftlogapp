import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:flutter/foundation.dart';

/// Where an entry was written.
enum EntrySource {
  app('Written here'),
  mcp('From Claude'),
  reflection('From Reflection'),
  api('From scripts');

  const EntrySource(this.filterLabel);

  final String filterLabel;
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
    required this.seed,
    this.caption,
    this.width = 4,
    this.height = 3,
  });

  final String id;

  /// Picks the picture that stands in for the photo until real ones load.
  final int seed;
  final String? caption;
  final int width;
  final int height;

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

@immutable
class ShareLink {
  const ShareLink({
    required this.id,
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
  final String label;
  final bool on;
  final DateTime? expiresAt;
  final int views;
  final bool photos;
  final bool mood;
  final bool tags;
  final bool people;

  String get url => 'https://driftlog.example/s/$id';

  ShareLink copyWith({
    bool? on,
    bool? photos,
    bool? mood,
    bool? tags,
    bool? people,
  }) => ShareLink(
    id: id,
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
    this.title,
    this.body = '',
    this.tags = const [],
    this.mood,
    this.source = EntrySource.app,
    this.client,
    this.photos = const [],
    this.revisions = const [],
    this.shares = const [],
    this.deletedAt,
  });

  final String id;
  final DateTime at;
  final String? title;
  final String body;
  final List<String> tags;
  final Mood? mood;
  final EntrySource source;
  final String? client;
  final List<Photo> photos;

  /// Newest first.
  final List<Revision> revisions;
  final List<ShareLink> shares;
  final DateTime? deletedAt;

  DateTime get day => dayOf(at);
  String get preview => previewOf(body);
  String? get via => sourceLabel(source, client);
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
    DateTime? Function()? deletedAt,
  }) => Entry(
    id: id,
    at: at ?? this.at,
    title: title == null ? this.title : title(),
    body: body ?? this.body,
    tags: tags ?? this.tags,
    mood: mood == null ? this.mood : mood(),
    source: source ?? this.source,
    client: client == null ? this.client : client(),
    photos: photos ?? this.photos,
    revisions: revisions ?? this.revisions,
    shares: shares ?? this.shares,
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
