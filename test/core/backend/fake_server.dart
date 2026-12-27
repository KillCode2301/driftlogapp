import 'dart:convert';
import 'dart:io';

import 'package:driftlogapp/core/backend/session_vault.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MemoryVault implements SessionVault {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? value) async => this.value = value;
}

const _json = {'content-type': 'application/json; charset=utf-8'};

/// Just enough of the web app to sync with: it keeps entries, and records
/// every change it's asked to make.
class FakeServer {
  late final client = MockClient(_answer);

  bool offline = false;
  bool sessionAlive = true;
  String user = 'user-1';

  /// Answers changes with this status when set, by op.
  final refuse = <String, int>{};

  /// Runs before a change is answered.
  Future<void> Function(Map<String, Object?> change)? onChange;

  final entries = <String, Map<String, Object?>>{};
  final trashed = <String>{};
  final changes = <Map<String, Object?>>[];
  final requests = <http.Request>[];
  int photosSent = 0;
  int _version = 0;

  Iterable<Object?> get ops => changes.map((c) => c['op']);

  String _stamp() =>
      DateTime.utc(2026, 12, 27, 8, 0, ++_version).toIso8601String();

  /// An edit made somewhere else, such as on the web.
  void put(String id, String body, {List<String> tags = const []}) =>
      entries[id] = {
        'id': id,
        'title': null,
        'body': body,
        'at': '2026-12-26T21:00:00',
        'zone': 'Indian/Maldives',
        'tags': tags,
        'mood': null,
        'source': 'app',
        'client': null,
        'updatedAt': _stamp(),
        'deletedAt': null,
        'photos': const <Object?>[],
        'undo': null,
      };

  Map<String, Object?> get snapshot => {
    'zone': {'name': 'Indian/Maldives', 'offsetMinutes': 300},
    'mcpUrl': null,
    'entries': entries.values.toList(),
    'tags': const <Object?>[],
    'storylines': const <Object?>[],
    'jots': const <Object?>[],
    'shares': const <Object?>[],
    'apps': const <Object?>[],
    'tokens': const <Object?>[],
  };

  http.Response _say(
    Object? body, [
    int status = 200,
    Map<String, String>? h,
  ]) => http.Response(jsonEncode(body), status, headers: {..._json, ...?h});

  Future<http.Response> _answer(http.Request req) async {
    requests.add(req);
    if (offline) throw const SocketException('No network');
    final path = req.url.path;
    if (path.startsWith('/storage/')) {
      if (req.method == 'PUT') photosSent++;
      return http.Response.bytes([1, 2, 3], 200);
    }
    if (path.startsWith('/api/auth/sign-in') ||
        path.startsWith('/api/auth/sign-up')) {
      if ((jsonDecode(req.body) as Map)['password'] == 'wrong-password') {
        return _say({'message': 'Invalid email or password'}, 401);
      }
      sessionAlive = true;
      return _say(
        {
          'user': {'id': user},
        },
        200,
        {
          'set-cookie':
              '__Secure-neon-auth.session_token=tok; Max-Age=604800; Path=/; '
              'Expires=Sun, 03 Jan 2027 08:00:00 GMT; HttpOnly; Secure,'
              '__Secure-neon-auth.local.session_data=jwt; Max-Age=300; Path=/',
        },
      );
    }
    if (path == '/api/auth/get-session') {
      return _say(sessionAlive ? {'session': <String, Object?>{}} : null);
    }
    if (path == '/api/auth/sign-out') return _say({'success': true});
    if (!sessionAlive ||
        !(req.headers['cookie'] ?? '').contains('session_token=tok')) {
      return _say({'error': 'Sign in first'}, 401);
    }
    if (path == '/api/app/journal') {
      final etag = '"v$_version"';
      if (req.headers['if-none-match'] == etag) return http.Response('', 304);
      return _say(snapshot, 200, {'etag': etag});
    }
    if (path == '/api/photos/presign') {
      return _say({
        'id': 'server-photo',
        'uploads': {'display': '/storage/a', 'thumb': '/storage/b'},
      });
    }
    if (path.endsWith('/complete')) return _say({'ok': true});
    if (path.startsWith('/api/photos/')) {
      return http.Response('', 302, headers: {'location': '/storage/x'});
    }
    if (path == '/api/app/changes') {
      final change = jsonDecode(req.body) as Map<String, Object?>;
      await onChange?.call(change);
      final status = refuse[change['op']];
      if (status != null) return _say({'error': 'No, thanks'}, status);
      if (change['op'] == 'saveEntry' && trashed.contains(change['id'])) {
        return _say({'error': 'Not found'}, 404);
      }
      changes.add(change);
      return _say({'result': _apply(change)});
    }
    return _say({'error': 'Not found'}, 404);
  }

  Object? _apply(Map<String, Object?> c) {
    if (c['op'] != 'saveEntry') {
      _version++;
      return null;
    }
    final id = c['id']! as String;
    final at = c['at'] ?? entries[id]?['at'];
    put(id, c['body']! as String, tags: (c['tags']! as List).cast());
    entries[id]!['at'] = at;
    return {'updatedAt': entries[id]!['updatedAt'], 'tags': c['tags']};
  }
}
