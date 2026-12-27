import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// The journal's files in the app's private storage: the copy itself, the
/// changes still to send, photos waiting to upload, and a cache of the others.
class JournalFiles {
  JournalFiles({required Directory data, required Directory cache})
    : _data = Directory('${data.path}/journal'),
      _waiting = Directory('${data.path}/journal/uploads'),
      _photos = Directory('${cache.path}/photos'),
      _exports = Directory('${cache.path}/exports');

  static Future<JournalFiles> open() async => JournalFiles(
    data: await getApplicationSupportDirectory(),
    cache: await getApplicationCacheDirectory(),
  );

  final Directory _data;
  final Directory _waiting;
  final Directory _photos;
  final Directory _exports;

  /// Writes happen one after another, so the last one always wins.
  Future<void> _writes = Future.value();

  Future<void> _write(Future<void> Function() work) =>
      _writes = _writes.catchError((_) {}).then((_) => work());

  Future<Object?> readJson(String name) async {
    try {
      final file = File('${_data.path}/$name.json');
      return await file.exists() ? jsonDecode(await file.readAsString()) : null;
    } on Object {
      // Unreadable is as good as gone; the server has the journal.
      return null;
    }
  }

  /// Replaces the file in one step, so a crash can't leave half of it.
  Future<void> writeJson(String name, Object? value) {
    final text = jsonEncode(value);
    return _write(() async {
      await _data.create(recursive: true);
      final fresh = File('${_data.path}/$name.new');
      await fresh.writeAsString(text, flush: true);
      await fresh.rename('${_data.path}/$name.json');
    });
  }

  // Photos -----------------------------------------------------------------------

  /// Ids come from the server and end up in paths, so only plain ones pass.
  static String _name(String id, {required bool thumb}) {
    if (!RegExp(r'^[\w-]{1,64}$').hasMatch(id)) {
      throw FormatException('Not a photo id', id);
    }
    return thumb ? '$id-thumb' : id;
  }

  Future<Uint8List?> readPhoto(String id, {required bool thumb}) async {
    final name = _name(id, thumb: thumb);
    for (final dir in [_waiting, _photos]) {
      final file = File('${dir.path}/$name');
      if (await file.exists()) return file.readAsBytes();
    }
    return null;
  }

  Future<void> _save(Directory dir, String name, Uint8List bytes) async {
    await dir.create(recursive: true);
    final fresh = File('${dir.path}/$name.new');
    await fresh.writeAsBytes(bytes, flush: true);
    await fresh.rename('${dir.path}/$name');
  }

  Future<void> cachePhoto(String id, Uint8List bytes, {required bool thumb}) =>
      _save(_photos, _name(id, thumb: thumb), bytes);

  Future<void> addUpload(String id, Uint8List display, Uint8List thumb) async {
    await _save(_waiting, _name(id, thumb: false), display);
    await _save(_waiting, _name(id, thumb: true), thumb);
  }

  /// Both files of an upload, or null when they're gone.
  Future<({Uint8List display, Uint8List thumb})?> readUpload(String id) async {
    final display = File('${_waiting.path}/${_name(id, thumb: false)}');
    final thumb = File('${_waiting.path}/${_name(id, thumb: true)}');
    if (!await display.exists() || !await thumb.exists()) return null;
    return (
      display: await display.readAsBytes(),
      thumb: await thumb.readAsBytes(),
    );
  }

  Future<void> removeUpload(String id) async {
    for (final thumb in [false, true]) {
      final file = File('${_waiting.path}/${_name(id, thumb: thumb)}');
      if (await file.exists()) await file.delete();
    }
  }

  /// Where to put an export. The one before it is removed.
  Future<File> newExport(String name) async {
    if (await _exports.exists()) await _exports.delete(recursive: true);
    await _exports.create(recursive: true);
    return File('${_exports.path}/$name');
  }

  /// Removes everything that belongs to the account.
  Future<void> wipe() => _write(() async {
    for (final dir in [_waiting, _photos, _exports]) {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
    for (final name in ['journal', 'unsent']) {
      final file = File('${_data.path}/$name.json');
      if (await file.exists()) await file.delete();
    }
  });
}
