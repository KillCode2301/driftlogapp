import 'dart:async';
import 'dart:io';

import 'package:driftlogapp/core/backend/driftlog_api.dart';
import 'package:driftlogapp/core/backend/journal_files.dart';
import 'package:driftlogapp/core/format/ulid.dart';
import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_data.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:flutter/foundation.dart';

/// Seconds between tries while the server can’t be reached.
const _waits = [3, 5, 10, 20, 30];

/// Keeps the store and the server the same.
///
/// The store changes at once. Each change also joins a queue on disk, which is
/// sent in order and survives restarts. The server's copy is only taken when
/// the queue is empty, so it can never undo something not yet sent.
class JournalSync implements JournalBackend {
  JournalSync({required this._api, required this._files, this._today});

  final DriftlogApi _api;
  final JournalFiles _files;
  final DateTime Function()? _today;
  late final JournalStore _store;

  List<Map<String, Object?>> _queue = [];
  Map<String, Object?>? _inFlight;
  String? _account;
  String? _etag;
  bool _loaded = false;
  bool _offline = false;

  /// The server may know something the store doesn't.
  bool _behind = false;

  /// Goes up when the account changes, so answers meant for the last one
  /// are ignored.
  int _epoch = 0;

  Future<void>? _draining;
  Future<void>? _pulling;
  Timer? _retry;
  int _failures = 0;
  Timer? _keeping;
  bool _closed = false;

  /// Entries whose text moved to a new entry because the old one was in the
  /// Trash on the server.
  final _moved = <String, String>{};

  /// For each entry, the versions this phone started from or made itself.
  final _ours = <String, ({Set<String?> versions, String latest})>{};

  final _cancelled = <String>{};
  final _photoLoads = <String, Future<Uint8List>>{};

  final _status = ValueNotifier<SyncStatus>((
    loaded: false,
    offline: false,
    unsent: 0,
  ));

  @override
  ValueListenable<SyncStatus> get status => _status;

  void _tell() {
    if (_closed) return;
    _status.value = (loaded: _loaded, offline: _offline, unsent: _queue.length);
  }

  @override
  String get origin => _api.origin;

  // Starting and stopping -----------------------------------------------------------

  /// Shows what the last run left on disk, then catches up with the server.
  Future<void> open(JournalStore store) async {
    _store = store;
    await _api.restore();
    if (await _files.readJson('theme') case final String theme) {
      store.useTheme(theme);
    }
    if (await _files.readJson('journal') case final Map<String, Object?> kept) {
      try {
        _account = kept['account'] as String?;
        if (kept['data'] case final Map<String, Object?> data) {
          store.apply(JournalData.fromJson(data, origin: origin));
          _etag = kept['etag'] as String?;
          _loaded = true;
        }
      } on Object {
        // Written by another version of the app; the server's copy replaces it.
      }
    }
    if (await _files.readJson('unsent') case final List<Object?> unsent) {
      _queue = unsent.cast<Map<String, Object?>>().toList();
    }
    _tell();
    store.signedIn = _api.hasSession;
    if (_api.hasSession) unawaited(refresh());
  }

  /// Writes the copy to disk now, for when the app may be about to stop.
  Future<void> keepNow() async {
    if (_keeping == null) return;
    _keeping!.cancel();
    _keeping = null;
    await _keep();
  }

  Future<void> _keep() => _files.writeJson('journal', {
    'account': _account,
    'etag': _etag,
    if (_loaded) 'data': _store.data.toJson(),
  });

  void _keepSoon() {
    _keeping ??= Timer(const Duration(milliseconds: 600), () {
      _keeping = null;
      unawaited(_keep());
    });
  }

  Future<void> _keepQueue() => _files.writeJson('unsent', _queue);

  @override
  void keepTheme(String name) => unawaited(_files.writeJson('theme', name));

  void close() {
    _closed = true;
    _epoch++;
    _retry?.cancel();
    _keeping?.cancel();
    _api.close();
    _status.dispose();
  }

  // Session --------------------------------------------------------------------------

  @override
  Future<void> signIn(
    String email,
    String password, {
    required bool create,
  }) async {
    final String account;
    try {
      account = await _api.signIn(email, password, create: create);
    } on Object catch (e) {
      throw JournalProblem(problemText(e));
    }
    // Signing back in after a session ran out keeps what's here, including
    // changes that weren't sent. Someone else starts clean.
    if (account != _account) await _wipe();
    _account = account;
    await _keep();
    _store.signedIn = true;
    unawaited(refresh());
  }

  @override
  Future<void> signOut() async {
    _epoch++;
    _store.signedIn = false;
    try {
      await _api.signOut().timeout(const Duration(seconds: 5));
    } on Object {
      // Offline: the session still goes from this phone.
    }
    await _api.forgetSession();
    await _wipe();
  }

  Future<void> _wipe() async {
    _epoch++;
    _retry?.cancel();
    _keeping?.cancel();
    _keeping = null;
    _queue = [];
    _account = _etag = null;
    _loaded = _offline = _behind = false;
    _failures = 0;
    _moved.clear();
    _ours.clear();
    _cancelled.clear();
    _photoLoads.clear();
    _store.apply(const JournalData());
    await _files.wipe();
    _tell();
  }

  /// After a refused request: false when the session has really ended. The
  /// server also refuses when it can't check a session, which passes.
  Future<bool> _stillSignedIn() async {
    try {
      if (await _api.sessionAlive()) return true;
    } on Object {
      return true;
    }
    await _api.forgetSession();
    _store
      ..signedIn = false
      ..report('Your session ended. Sign in again to go on.');
    return false;
  }

  // Sending ----------------------------------------------------------------------------

  @override
  void send(Map<String, Object?> change) {
    final moved = _moved[change['id']];
    if (moved != null) change = {...change, 'id': moved};
    final last = _queue.lastOrNull;
    final sameAsLast =
        last != null &&
        !identical(last, _inFlight) &&
        const {'saveEntry', 'setMood'}.contains(change['op']) &&
        last['op'] == change['op'] &&
        last['id'] == change['id'];
    if (sameAsLast) {
      // Only the newest text matters, still measured from where it began.
      _queue.last = {
        for (final MapEntry(:key, :value) in change.entries)
          if (key != 'base') key: value,
        'at': ?(change['at'] ?? last['at']),
        'base': ?last['base'],
      };
    } else {
      _queue.add(change);
    }
    unawaited(_keepQueue());
    _keepSoon();
    _tell();
    unawaited(_drain());
  }

  Future<void> _drain() =>
      _draining ??= _sendAll().whenComplete(() => _draining = null);

  Future<void> _sendAll() async {
    // Let changes made in the same breath join the queue first.
    await null;
    _retry?.cancel();
    final epoch = _epoch;
    while (_queue.isNotEmpty) {
      if (!_store.signedIn) return;
      final change = _inFlight = _queue.first;
      try {
        final result = await _perform(change);
        if (epoch != _epoch) return;
        _queue.removeAt(0);
        _settle(change, result);
      } on Object catch (e) {
        if (epoch != _epoch) return;
        if (!await _keepsGoing(e)) return;
        if (epoch != _epoch) return;
        _queue.removeAt(0);
        _refused(change, e);
      } finally {
        _inFlight = null;
      }
      _reached();
      unawaited(_keepQueue());
      _keepSoon();
      _tell();
    }
    if (_behind) await _pull();
  }

  Future<Object?> _perform(Map<String, Object?> change) async {
    if (change['op'] != 'uploadPhoto') {
      return _api.change(
        change['op'] == 'saveEntry' ? _fromOurLatest(change) : change,
      );
    }
    final id = change['id']! as String;
    final files = await _files.readUpload(id);
    if (files == null) {
      throw const ApiException(400, 'The photo is no longer on this phone.');
    }
    final photo = await _api.uploadPhoto(
      change['entryId']! as String,
      PreparedPhoto(
        hash: change['hash']! as String,
        width: change['width']! as int,
        height: change['height']! as int,
        takenAt: DateTime.tryParse('${change['takenAt']}'),
        display: files.display,
        thumb: files.thumb,
      ),
    );
    await _files.cachePhoto(photo, files.display, thumb: false);
    await _files.cachePhoto(photo, files.thumb, thumb: true);
    return photo;
  }

  /// Our own saves in a row aren't a conflict; anyone else's in between is.
  Map<String, Object?> _fromOurLatest(Map<String, Object?> change) {
    final ours = _ours[change['id']];
    return ours == null || !ours.versions.contains(change['base'])
        ? change
        : {...change, 'base': ours.latest};
  }

  /// What the server's answer means for the store.
  void _settle(Map<String, Object?> change, Object? result) {
    final id = change['id'] as String?;
    switch (change['op']) {
      case 'saveEntry' when result is Map<String, Object?>:
        final version = result['updatedAt']! as String;
        _ours[id!] = (
          versions: {
            ...?_ours[id]?.versions,
            change['base'] as String?,
            version,
          },
          latest: version,
        );
        final newer = _queue.any(
          (c) => c['op'] == 'saveEntry' && c['id'] == id,
        );
        _store.entrySaved(
          id,
          updatedAt: version,
          tags: newer ? null : (result['tags']! as List).cast<String>(),
        );
      case 'uploadPhoto':
        final photo = result! as String;
        final entryId = change['entryId']! as String;
        unawaited(_files.removeUpload(id!));
        if (_cancelled.remove(id)) {
          send({'op': 'removePhoto', 'entryId': entryId, 'photoId': photo});
        } else {
          _store.photoUploaded(entryId, id, photo);
        }
      // Their effects reach further than the store can work out by itself.
      case 'renameTag' ||
          'mergeTag' ||
          'deleteTag' ||
          'setPerson' ||
          'restoreEntry' ||
          'trashEntry':
        _behind = true;
    }
  }

  /// The server will never take this change.
  void _refused(Map<String, Object?> change, Object error) {
    final id = change['id'] as String?;
    _behind = true;
    _etag = null;
    if (change['op'] == 'saveEntry' &&
        error is ApiException &&
        error.status == HttpStatus.notFound &&
        !_moved.containsValue(id)) {
      // It was deleted elsewhere. What was written here must not go with it.
      final copy = _moved[id!] = ulid();
      final at = change['at'] ?? wallClock(_store.entry(id)?.at ?? _store.now);
      _queue = [
        {...change, 'id': copy, 'at': at}..remove('base'),
        for (final c in _queue)
          if (c['id'] == id) {...c, 'id': copy} else c,
      ];
      _store.report('This entry was in the Trash. Your text is in a new one.');
      return;
    }
    if (change['op'] == 'uploadPhoto') {
      _cancelled.remove(id);
      unawaited(_files.removeUpload(id!));
    }
    _store.report(problemText(error));
  }

  /// Sorts out a failed request. True when the server refused the request
  /// itself; otherwise it's tried again later, or not at all once signed out.
  Future<bool> _keepsGoing(Object error) async {
    if (error is ApiException) {
      if (error.permanent) return true;
      if (error.signedOut && !await _stillSignedIn()) return false;
    }
    if (_closed) return false;
    _offline = isOffline(error);
    _tell();
    _retry?.cancel();
    _retry = Timer(
      Duration(seconds: _waits[_failures.clamp(0, _waits.length - 1)]),
      refresh,
    );
    _failures++;
    return false;
  }

  void _reached() {
    _offline = false;
    _failures = 0;
  }

  // Fetching ---------------------------------------------------------------------------

  @override
  Future<void> refresh() async {
    if (!_store.signedIn || _closed) return;
    _behind = true;
    await _drain();
    if (_behind && _queue.isEmpty) await _pull();
  }

  Future<void> _pull() =>
      _pulling ??= _fetch().whenComplete(() => _pulling = null);

  Future<void> _fetch() async {
    final epoch = _epoch;
    for (var tries = 0; tries < 3; tries++) {
      if (!_store.signedIn || _queue.isNotEmpty) return;
      final version = _store.version;
      try {
        final res = await _api.journal(_etag);
        if (epoch != _epoch) return;
        // Something was written meanwhile, so this answer is already old.
        if (_queue.isNotEmpty) return;
        if (_store.version != version) continue;
        if (res != null) {
          _store.apply(JournalData.fromJson(res.json, origin: origin));
          _etag = res.etag;
          _loaded = true;
          _keepSoon();
        }
        _behind = false;
        _reached();
        _tell();
        return;
      } on Object catch (e) {
        if (epoch != _epoch) return;
        if (await _keepsGoing(e)) _store.report(problemText(e));
        return;
      }
    }
  }

  // Asking -----------------------------------------------------------------------------

  /// Turns any failure into words for the person.
  Future<T> _answer<T>(Future<T> Function() work) async {
    try {
      final out = await work();
      _reached();
      _tell();
      return out;
    } on JournalProblem {
      rethrow;
    } on Object catch (e) {
      if (e is ApiException && e.signedOut) unawaited(_stillSignedIn());
      throw JournalProblem(problemText(e));
    }
  }

  /// What's waiting must arrive first: the question may be about it.
  Future<void> _caughtUp() async {
    await _drain();
    if (_queue.isNotEmpty) throw const JournalProblem(offlineText);
  }

  @override
  Future<Object?> ask(Map<String, Object?> change) => _answer(() async {
    await _caughtUp();
    final result = await _api.change(change);
    _behind = true;
    await _pull();
    return result;
  });

  @override
  Future<List<Revision>> revisions(String entryId) => _answer(() async {
    await _caughtUp();
    return [
      for (final r in await _api.revisions(entryId))
        revisionFromJson(r! as Map<String, Object?>),
    ];
  });

  @override
  Future<SettingsInfo> settings() =>
      _answer(() async => settingsFromJson(await _api.settings()));

  @override
  Future<File> export() => _answer(() async {
    await _caughtUp();
    final day = (_today?.call() ?? _store.now).toIso8601String();
    final file = await _files.newExport('driftlog-${day.substring(0, 10)}.zip');
    await _api.export(file);
    return file;
  });

  // Photos -----------------------------------------------------------------------------

  @override
  Future<void> uploadPhoto(
    String entryId,
    String id,
    PreparedPhoto photo,
  ) async {
    await _files.addUpload(id, photo.display, photo.thumb);
    send({
      'op': 'uploadPhoto',
      'entryId': _moved[entryId] ?? entryId,
      'id': id,
      'hash': photo.hash,
      'width': photo.width,
      'height': photo.height,
      'takenAt': photo.takenAt?.toIso8601String(),
    });
  }

  @override
  void cancelUpload(String entryId, String id) {
    if (_inFlight?['id'] == id) {
      _cancelled.add(id);
      return;
    }
    _queue.removeWhere((c) => c['op'] == 'uploadPhoto' && c['id'] == id);
    unawaited(_files.removeUpload(id));
    unawaited(_keepQueue());
    _tell();
  }

  @override
  Future<Uint8List> photo(String id, {required bool thumb}) {
    // Block body: returning the removed future here would make it wait for
    // itself.
    return _photoLoads['$id $thumb'] ??= _photo(id, thumb: thumb).whenComplete(
      () {
        _photoLoads.remove('$id $thumb');
      },
    );
  }

  Future<Uint8List> _photo(String id, {required bool thumb}) async {
    final epoch = _epoch;
    final kept = await _files.readPhoto(id, thumb: thumb);
    if (kept != null) return kept;
    final bytes = await _api.photo(id, thumb: thumb);
    if (epoch == _epoch) await _files.cachePhoto(id, bytes, thumb: thumb);
    return bytes;
  }
}

const offlineText = 'You’re offline. Try again when you’re connected.';

/// What to say about an error.
String problemText(Object error) => switch (error) {
  JournalProblem(:final message) => message,
  ApiException(status: 429) => 'Too many tries. Wait a minute, then try again.',
  ApiException(:final status) when status >= 500 =>
    'The server had a problem. Try again in a moment.',
  ApiException(:final message) => message,
  _ when isOffline(error) => offlineText,
  _ => 'Something went wrong. Try again.',
};
