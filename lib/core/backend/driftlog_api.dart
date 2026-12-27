import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:driftlogapp/core/backend/session_vault.dart';
import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:http/http.dart' as http;

/// The server answered, but not with what was asked for.
class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  bool get signedOut => status == 401;

  /// Sending the same thing again would only fail again.
  bool get permanent =>
      status >= 400 &&
      status < 500 &&
      !const {401, 408, 425, 429}.contains(status);

  @override
  String toString() => message;
}

/// True for errors that mean the server couldn't be reached.
bool isOffline(Object error) =>
    error is SocketException ||
    error is TimeoutException ||
    error is http.ClientException ||
    error is HandshakeException;

/// Talks to the Driftlog web app. It signs in as a browser does and keeps the
/// session cookies, which go to that server and nowhere else.
class DriftlogApi {
  DriftlogApi(Uri server, {required this._vault, http.Client? client})
    : origin = server.origin,
      _http = client ?? http.Client();

  /// For example `https://driftlog.example`.
  final String origin;
  final SessionVault _vault;
  final http.Client _http;
  final _cookies = <String, String>{};

  static const _timeout = Duration(seconds: 30);

  /// Renewed every few minutes, so not worth writing to the vault.
  static bool _shortLived(String cookie) => cookie.endsWith('.session_data');

  bool get hasSession => _cookies.keys.any((k) => k.endsWith('.session_token'));

  /// Picks up the session from the last run.
  Future<void> restore() async {
    final saved = await _vault.read();
    if (saved == null) return;
    try {
      final json = jsonDecode(saved) as Map<String, Object?>;
      // A session belongs to one server; another must never see it.
      if (json['origin'] == origin) {
        _cookies.addAll((json['cookies']! as Map).cast<String, String>());
      }
    } on Object {
      await _vault.write(null);
    }
  }

  Future<void> forgetSession() async {
    _cookies.clear();
    await _vault.write(null);
  }

  Future<void> _keepCookies(http.BaseResponse res) async {
    final before = _lasting();
    for (final line
        in res.headersSplitValues['set-cookie'] ?? const <String>[]) {
      try {
        final c = Cookie.fromSetCookieValue(line);
        final ended =
            c.value.isEmpty ||
            (c.maxAge != null && c.maxAge! <= 0) ||
            (c.maxAge == null &&
                c.expires != null &&
                c.expires!.isBefore(DateTime.now()));
        if (ended) {
          _cookies.remove(c.name);
        } else {
          _cookies[c.name] = c.value;
        }
      } on FormatException {
        // Not a cookie we can keep.
      }
    }
    final after = _lasting();
    if (after != before) {
      await _vault.write(hasSession ? after : null);
    }
  }

  String _lasting() => jsonEncode({
    'origin': origin,
    'cookies': {
      for (final MapEntry(:key, :value) in _cookies.entries)
        if (!_shortLived(key)) key: value,
    },
  });

  Future<http.StreamedResponse> _open(
    String method,
    String path, {
    Object? json,
    Map<String, String> headers = const {},
  }) async {
    final req = http.Request(method, Uri.parse('$origin$path'))
      ..followRedirects = false
      ..headers.addAll({
        'accept': 'application/json',
        // How the sign-in shows in the access log.
        'user-agent': 'Driftlog/1 (${Platform.isIOS ? 'iPhone' : 'Android'})',
        if (_cookies.isNotEmpty)
          'cookie': [
            for (final MapEntry(:key, :value) in _cookies.entries)
              '$key=$value',
          ].join('; '),
        ...headers,
      });
    if (json != null) {
      req.headers['content-type'] = 'application/json; charset=utf-8';
      req.bodyBytes = utf8.encode(jsonEncode(json));
    }
    final res = await _http.send(req).timeout(_timeout);
    await _keepCookies(res);
    return res;
  }

  Future<http.Response> _ask(
    String method,
    String path, {
    Object? json,
    Map<String, String> headers = const {},
  }) async {
    final res = await http.Response.fromStream(
      await _open(method, path, json: json, headers: headers),
    ).timeout(_timeout);
    if (res.statusCode >= 200 && res.statusCode < 300 ||
        res.statusCode == HttpStatus.notModified ||
        res.statusCode == HttpStatus.found) {
      return res;
    }
    throw ApiException(res.statusCode, _errorIn(res));
  }

  static String _errorIn(http.Response res) {
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      final text = body['error'] ?? body['message'];
      if (text is String && text.isNotEmpty) return text;
    } on Object {
      // Not one of our answers; say what happened instead.
    }
    return 'The server had a problem (${res.statusCode}).';
  }

  Map<String, Object?> _object(http.Response res) =>
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, Object?>;

  // Session --------------------------------------------------------------------

  /// Signs in, or makes the account first. Returns the account's id.
  Future<String> signIn(
    String email,
    String password, {
    bool create = false,
  }) async {
    _cookies.clear();
    final res = await _ask(
      'POST',
      create ? '/api/auth/sign-up/email' : '/api/auth/sign-in/email',
      headers: {'origin': origin},
      json: {
        'email': email,
        'password': password,
        if (create) 'name': email.split('@').first,
      },
    );
    final user = _object(res)['user'];
    if (user is! Map || !hasSession) {
      throw const ApiException(500, 'Sign-in failed. Try again.');
    }
    return user['id'] as String;
  }

  Future<void> signOut() => _ask(
    'POST',
    '/api/auth/sign-out',
    headers: {'origin': origin},
    json: const <String, Object?>{},
  );

  /// Whether the server still knows this session. Throws when it can't say.
  Future<bool> sessionAlive() async {
    final res = await _ask('GET', '/api/auth/get-session');
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    return body is Map && body['session'] != null;
  }

  // Journal --------------------------------------------------------------------

  /// The whole journal, or null when it's still the one with [etag].
  Future<({Map<String, Object?> json, String? etag})?> journal(
    String? etag,
  ) async {
    final res = await _ask(
      'GET',
      '/api/app/journal',
      headers: {'if-none-match': ?etag},
    );
    if (res.statusCode == HttpStatus.notModified) return null;
    return (json: _object(res), etag: res.headers['etag']);
  }

  /// Makes one change. Returns what the server says about it, if anything.
  Future<Object?> change(Map<String, Object?> change) async =>
      _object(await _ask('POST', '/api/app/changes', json: change))['result'];

  Future<List<Object?>> revisions(String entryId) async =>
      _object(
            await _ask('GET', '/api/app/entries/$entryId/revisions'),
          )['revisions']!
          as List<Object?>;

  Future<Map<String, Object?>> settings() async =>
      _object(await _ask('GET', '/api/app/settings'));

  // Files ----------------------------------------------------------------------

  /// The picture itself. The server answers with a short-lived link to the
  /// storage, which is opened without the session.
  Future<Uint8List> photo(String id, {required bool thumb}) async {
    final res = await _ask(
      'GET',
      '/api/photos/$id${thumb ? '?size=thumb' : ''}',
    );
    final to = res.headers['location'];
    if (to == null) throw const ApiException(404, 'Not found');
    final file = await _http
        .get(Uri.parse('$origin/').resolve(to))
        .timeout(_timeout);
    if (file.statusCode != HttpStatus.ok) {
      throw ApiException(file.statusCode, 'Couldn’t load the photo.');
    }
    return file.bodyBytes;
  }

  /// Uploads a photo onto an entry. Returns the id the server gave it.
  Future<String> uploadPhoto(String entryId, PreparedPhoto photo) async {
    final start = _object(
      await _ask(
        'POST',
        '/api/photos/presign',
        json: {
          'entryId': entryId,
          'hash': photo.hash,
          'width': photo.width,
          'height': photo.height,
          'bytes': photo.display.length,
          'thumbBytes': photo.thumb.length,
          'mime': 'image/jpeg',
          'takenAt': photo.takenAt?.toUtc().toIso8601String(),
        },
      ),
    );
    final id = start['id']! as String;
    if (start['uploads'] case {
      'display': final String display,
      'thumb': final String thumb,
    }) {
      await Future.wait([
        _put(display, photo.display),
        _put(thumb, photo.thumb),
      ]);
      await _ask('POST', '/api/photos/$id/complete');
    }
    return id;
  }

  Future<void> _put(String url, Uint8List bytes) async {
    final res = await _http
        .put(
          Uri.parse('$origin/').resolve(url),
          headers: {'content-type': 'image/jpeg'},
          body: bytes,
        )
        .timeout(const Duration(minutes: 2));
    if (res.statusCode >= 300) {
      // The link may have run out; a new try gets a new one.
      throw ApiException(503, 'The photo didn’t upload (${res.statusCode}).');
    }
  }

  /// Saves everything the server exports into [file].
  Future<void> export(File file) async {
    final res = await _open('GET', '/api/export');
    if (res.statusCode != HttpStatus.ok) {
      throw ApiException(
        res.statusCode,
        _errorIn(await http.Response.fromStream(res)),
      );
    }
    final out = file.openWrite();
    try {
      // Large journals take a while; only silence counts as a failure.
      await out.addStream(res.stream.timeout(const Duration(minutes: 1)));
    } finally {
      await out.close();
    }
  }

  void close() => _http.close();
}
