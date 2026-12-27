import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';

/// Everything in a journal at one moment, as the server sends it and as the
/// phone keeps it on disk.
///
/// Times are wall-clock times with no zone: an entry's in the zone it was
/// written in, everything else in the journal's own zone. They're shown as
/// they are, whatever zone the phone is in.
class JournalData {
  const JournalData({
    this.entries = const [],
    this.tags = const [],
    this.storylines = const [],
    this.jots = const [],
    this.apps = const [],
    this.tokens = const [],
    this.offset,
    this.mcpUrl,
  });

  factory JournalData.fromJson(
    Map<String, Object?> json, {
    required String origin,
  }) {
    final shares = <String, List<ShareLink>>{};
    for (final s in _maps(json['shares'])) {
      (shares[s['entryId']! as String] ??= []).add(shareFromJson(s, origin));
    }
    final zone = json['zone'] as Map<String, Object?>?;
    return JournalData(
      offset: zone == null
          ? null
          : Duration(minutes: zone['offsetMinutes']! as int),
      mcpUrl: json['mcpUrl'] as String?,
      entries: [
        for (final e in _maps(json['entries']))
          Entry(
            id: e['id']! as String,
            at: _time(e['at']),
            zone: e['zone'] as String?,
            title: e['title'] as String?,
            body: e['body']! as String,
            tags: _strings(e['tags']),
            mood: _mood(e['mood']),
            source: _source(e['source']),
            client: e['client'] as String?,
            updatedAt: e['updatedAt'] as String?,
            deletedAt: _timeOrNull(e['deletedAt']),
            photos: [
              for (final p in _maps(e['photos']))
                Photo(
                  id: p['id']! as String,
                  caption: p['caption'] as String?,
                  width: p['width']! as int,
                  height: p['height']! as int,
                  uploading: p['uploading'] == true,
                ),
            ],
            undo: switch (e['undo']) {
              final Map<String, Object?> u => AppChange(
                revisionId: u['id']! as String,
                at: _time(u['at']),
                client: u['client'] as String?,
              ),
              _ => null,
            },
            shares: shares[e['id']] ?? const [],
          ),
      ],
      tags: [
        for (final t in _maps(json['tags']))
          Tag(
            id: t['id']! as String,
            name: t['name']! as String,
            person: t['person'] == true,
            about: t['about'] as String?,
            aboutAt: _timeOrNull(t['aboutAt']),
            lately: t['lately'] as String?,
            latelyAt: _timeOrNull(t['latelyAt']),
          ),
      ],
      storylines: [
        for (final s in _maps(json['storylines']))
          Storyline(
            id: s['id']! as String,
            name: s['name']! as String,
            summary: s['summary'] as String? ?? '',
            open: s['open'] != false,
            entryIds: _strings(s['entryIds']).toSet(),
          ),
      ],
      jots: [
        for (final j in _maps(json['jots']))
          Jot(
            id: j['id']! as String,
            body: j['body']! as String,
            at: _time(j['at']),
          ),
      ],
      apps: [
        for (final a in _maps(json['apps']))
          ConnectedApp(
            id: a['id']! as String,
            name: a['name']! as String,
            lastUsedAt: _time(a['lastUsedAt']),
          ),
      ],
      tokens: [
        for (final t in _maps(json['tokens']))
          ApiToken(
            id: t['id']! as String,
            name: t['name']! as String,
            prefix: t['prefix']! as String,
            createdAt: _time(t['createdAt']),
            lastUsedAt: _timeOrNull(t['lastUsedAt']),
          ),
      ],
    );
  }

  final List<Entry> entries;
  final List<Tag> tags;
  final List<Storyline> storylines;
  final List<Jot> jots;
  final List<ConnectedApp> apps;
  final List<ApiToken> tokens;

  /// How far the journal's zone is from UTC.
  final Duration? offset;
  final String? mcpUrl;

  /// The same shape [JournalData.fromJson] reads.
  Map<String, Object?> toJson() => {
    if (offset != null) 'zone': {'offsetMinutes': offset!.inMinutes},
    'mcpUrl': mcpUrl,
    'entries': [
      for (final e in entries)
        {
          'id': e.id,
          'at': wallClock(e.at),
          'zone': e.zone,
          'title': e.title,
          'body': e.body,
          'tags': e.tags,
          'mood': e.mood?.label,
          'source': e.source.wire,
          'client': e.client,
          'updatedAt': e.updatedAt,
          'deletedAt': _wallOrNull(e.deletedAt),
          'photos': [
            for (final p in e.photos)
              {
                'id': p.id,
                'caption': p.caption,
                'width': p.width,
                'height': p.height,
                if (p.uploading) 'uploading': true,
              },
          ],
          'undo': switch (e.undo) {
            null => null,
            final u => {
              'id': u.revisionId,
              'at': wallClock(u.at),
              'client': u.client,
            },
          },
        },
    ],
    'shares': [
      for (final e in entries)
        for (final s in e.shares)
          {
            'id': s.id,
            'entryId': e.id,
            'path': Uri.parse(s.url).path,
            'label': s.label,
            'on': s.on,
            'expiresAt': _wallOrNull(s.expiresAt),
            'views': s.views,
            'photos': s.photos,
            'mood': s.mood,
            'tags': s.tags,
            'people': s.people,
          },
    ],
    'tags': [
      for (final t in tags)
        {
          'id': t.id,
          'name': t.name,
          'person': t.person,
          'about': t.about,
          'aboutAt': _wallOrNull(t.aboutAt),
          'lately': t.lately,
          'latelyAt': _wallOrNull(t.latelyAt),
        },
    ],
    'storylines': [
      for (final s in storylines)
        {
          'id': s.id,
          'name': s.name,
          'summary': s.summary,
          'open': s.open,
          'entryIds': s.entryIds.toList(),
        },
    ],
    'jots': [
      for (final j in jots) {'id': j.id, 'body': j.body, 'at': wallClock(j.at)},
    ],
    'apps': [
      for (final a in apps)
        {'id': a.id, 'name': a.name, 'lastUsedAt': wallClock(a.lastUsedAt)},
    ],
    'tokens': [
      for (final t in tokens)
        {
          'id': t.id,
          'name': t.name,
          'prefix': t.prefix,
          'createdAt': wallClock(t.createdAt),
          'lastUsedAt': _wallOrNull(t.lastUsedAt),
        },
    ],
  };
}

ShareLink shareFromJson(Map<String, Object?> s, String origin) => ShareLink(
  id: s['id']! as String,
  url: '$origin${s['path']}',
  label: s['label'] as String? ?? '',
  on: s['on'] == true,
  expiresAt: _timeOrNull(s['expiresAt']),
  views: s['views'] as int? ?? 0,
  photos: s['photos'] == true,
  mood: s['mood'] == true,
  tags: s['tags'] == true,
  people: s['people'] == true,
);

Revision revisionFromJson(Map<String, Object?> r) => Revision(
  id: r['id']! as String,
  at: _time(r['at']),
  title: r['title'] as String?,
  body: r['body']! as String,
  tags: _strings(r['tags']),
  replacedBy: _source(r['source']),
  client: r['client'] as String?,
);

SettingsInfo settingsFromJson(Map<String, Object?> json) => SettingsInfo(
  backups: switch (json['backups']) {
    final Map<String, Object?> b => (
      latest: b['latest'] as String?,
      daily: b['daily']! as int,
      monthly: b['monthly']! as int,
    ),
    _ => null,
  },
  restoreTest: switch (json['restoreTest']) {
    final Map<String, Object?> t => RestoreTest(
      ok: t['ok'] == true,
      at: _time(t['at']),
      copyAt: _timeOrNull(t['copyAt']),
      restored: t['restored']! as int,
      inCopy: t['inCopy']! as int,
      live: t['live']! as int,
      error: t['error'] as String?,
    ),
    _ => null,
  },
  access: [
    for (final a in _maps(json['access']))
      AccessEvent(
        kind: switch (a['kind']) {
          'sign-in' => 'Signed in',
          'mcp' => 'AI app',
          'api' => 'API token',
          'export' => 'Export',
          'import' => 'Import',
          final other => '$other',
        },
        at: _time(a['at']),
        client: a['client'] as String?,
        detail: a['detail'] as String?,
      ),
  ],
);

/// "2026-12-12T01:30:00", without a zone.
String wallClock(DateTime at) {
  String two(int n) => '$n'.padLeft(2, '0');
  return '${'${at.year}'.padLeft(4, '0')}-${two(at.month)}-${two(at.day)}'
      'T${two(at.hour)}:${two(at.minute)}:${two(at.second)}';
}

String? _wallOrNull(DateTime? at) => at == null ? null : wallClock(at);
DateTime _time(Object? wall) => DateTime.parse(wall! as String);
DateTime? _timeOrNull(Object? wall) => wall == null ? null : _time(wall);

Iterable<Map<String, Object?>> _maps(Object? list) =>
    (list as List? ?? const []).cast<Map<String, Object?>>();
List<String> _strings(Object? list) => (list! as List).cast<String>();

Mood? _mood(Object? label) {
  for (final m in Mood.values) {
    if (m.label == label) return m;
  }
  return null;
}

EntrySource _source(Object? wire) => EntrySource.values.firstWhere(
  (s) => s.wire == wire,
  orElse: () => EntrySource.app,
);
