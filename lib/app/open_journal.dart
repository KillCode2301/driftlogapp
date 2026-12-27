import 'package:driftlogapp/core/backend/driftlog_api.dart';
import 'package:driftlogapp/core/backend/journal_files.dart';
import 'package:driftlogapp/core/backend/journal_sync.dart';
import 'package:driftlogapp/core/backend/session_vault.dart';
import 'package:driftlogapp/core/config.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The journal this build is for: the one on [serverUrl], or a sample.
Future<JournalStore> openJournal() async {
  if (serverUrl.isEmpty) return JournalStore();
  final server = Uri.parse(serverUrl);
  if (!server.isScheme('https') && (kReleaseMode || !server.isScheme('http'))) {
    throw ArgumentError.value(serverUrl, 'DRIFTLOG_URL', 'needs https');
  }
  final sync = JournalSync(
    api: DriftlogApi(server, vault: const SecureSessionVault()),
    files: await JournalFiles.open(),
  );
  final store = JournalStore.connected(sync);
  await sync.open(store);
  // Catch up when the app comes back, and put everything on disk before it
  // may be stopped.
  AppLifecycleListener(onResume: sync.refresh, onHide: sync.keepNow);
  return store;
}
