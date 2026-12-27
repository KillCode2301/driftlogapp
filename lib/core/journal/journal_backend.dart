import 'dart:io';

import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:flutter/foundation.dart';

/// How the phone's copy of the journal stands against the server's.
typedef SyncStatus = ({
  /// There is a copy to show, from this run or an earlier one.
  bool loaded,

  /// The last try didn't reach the server.
  bool offline,

  /// Changes made here that the server hasn't confirmed.
  int unsent,
});

/// Something didn't work, with a [message] to show as it is.
class JournalProblem implements Exception {
  const JournalProblem(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What [JournalStore] needs from whatever keeps the journal for real.
abstract interface class JournalBackend {
  ValueListenable<SyncStatus> get status;

  /// The server's address, for links people can open.
  String get origin;

  Future<void> signIn(String email, String password, {required bool create});

  /// Ends the session and removes the journal from this phone.
  Future<void> signOut();

  /// Sends what's waiting, then fetches what changed elsewhere.
  Future<void> refresh();

  /// Queues a change the store has already made. It's sent when it can be.
  void send(Map<String, Object?> change);

  /// Makes a change that needs an answer, so it fails when offline.
  Future<Object?> ask(Map<String, Object?> change);

  Future<List<Revision>> revisions(String entryId);
  Future<SettingsInfo> settings();

  /// Everything as one zip file.
  Future<File> export();

  Future<void> uploadPhoto(String entryId, String id, PreparedPhoto photo);
  void cancelUpload(String entryId, String id);
  Future<Uint8List> photo(String id, {required bool thumb});

  void keepTheme(String name);
}
