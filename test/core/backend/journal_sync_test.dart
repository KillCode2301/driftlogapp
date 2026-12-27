import 'dart:io';
import 'dart:typed_data';

import 'package:driftlogapp/core/backend/driftlog_api.dart';
import 'package:driftlogapp/core/backend/journal_files.dart';
import 'package:driftlogapp/core/backend/journal_sync.dart';
import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';
import 'package:driftlogapp/core/photos/prepare_photo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_server.dart';

void main() {
  late Directory dir;
  late FakeServer server;
  late MemoryVault vault;
  late JournalStore store;
  late JournalSync sync;
  late List<String> problems;

  /// Starts the app, as if from cold.
  Future<void> launch() async {
    sync = JournalSync(
      api: DriftlogApi(
        Uri.parse('https://journal.test'),
        vault: vault,
        client: server.client,
      ),
      files: JournalFiles(
        data: Directory('${dir.path}/data'),
        cache: Directory('${dir.path}/cache'),
      ),
    );
    store = JournalStore.connected(
      sync,
      clock: () => DateTime.utc(2026, 12, 27, 20, 30),
    );
    store.problems.listen(problems.add);
    await sync.open(store);
  }

  Future<void> quit() async {
    await sync.keepNow();
    sync.close();
    store.dispose();
  }

  Future<void> signIn() =>
      store.signIn('writer@example.com', 'long-enough', create: false);

  Future<void> until(bool Function() ready) async {
    for (var i = 0; i < 200 && !ready(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(ready(), isTrue, reason: 'waited two seconds');
  }

  Entry fresh(String id, String body) =>
      Entry(id: id, at: DateTime(2026, 12, 28, 1, 30), body: body);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('driftlog-test');
    server = FakeServer()..put('one', 'First');
    vault = MemoryVault();
    problems = [];
    await launch();
  });

  tearDown(() async {
    await quit();
    await dir.delete(recursive: true);
  });

  test('signing in fetches the journal, in its own time zone', () async {
    expect(store.signedIn, isFalse);
    await signIn();
    await until(() => store.status.value.loaded);
    expect(store.entry('one')!.body, 'First');
    expect(store.now, DateTime(2026, 12, 28, 1, 30));
    // The short-lived cookie isn't worth keeping.
    expect(vault.value, contains('session_token'));
    expect(vault.value, isNot(contains('session_data')));
  });

  test('a wrong password says so and keeps nothing', () async {
    await expectLater(
      store.signIn('writer@example.com', 'wrong-password', create: false),
      throwsA(
        isA<JournalProblem>().having(
          (e) => e.message,
          'message',
          'Invalid email or password',
        ),
      ),
    );
    expect(store.signedIn, isFalse);
    expect(vault.value, isNull);
  });

  test('the next start shows the journal without a connection', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    await quit();
    server.offline = true;
    await launch();
    expect(store.signedIn, isTrue);
    expect(store.entry('one')!.body, 'First');
    await until(() => store.status.value.offline);
  });

  test('writing offline survives a restart and is sent later', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server.offline = true;
    store
      ..saveEntry(fresh('two', 'On the ferry'))
      ..setMood('two', Mood.values.first);
    await until(() => store.status.value.offline);
    expect(store.status.value.unsent, 2);
    await quit();

    await launch();
    expect(store.entry('two')!.body, 'On the ferry');
    server.offline = false;
    await store.refresh();
    expect(server.ops, ['saveEntry', 'setMood']);
    expect(server.entries['two']!['body'], 'On the ferry');
    expect(server.entries['two']!['at'], '2026-12-28T01:30:00');
    expect(store.status.value, (loaded: true, offline: false, unsent: 0));
  });

  test('saves waiting for the same entry become one', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    final base = store.entry('one')!.updatedAt;
    server.offline = true;
    for (final body in ['a', 'ab', 'abc']) {
      store.saveEntry(store.entry('one')!.copyWith(body: body));
    }
    await until(() => store.status.value.offline);
    server.offline = false;
    await store.refresh();
    expect(server.changes, hasLength(lessThanOrEqualTo(2)));
    expect(server.changes.last['body'], 'abc');
    expect(server.changes.first['base'], base);
  });

  test(
    'saves in a row build on each other, not on what they replaced',
    () async {
      await signIn();
      await until(() => store.status.value.loaded);
      final opened = store.entry('one')!;
      store.saveEntry(opened.copyWith(body: 'a'));
      await until(() => server.changes.length == 1);
      await until(() => store.status.value.unsent == 0);
      // The editor still holds the entry as it was opened.
      store.saveEntry(opened.copyWith(body: 'ab'));
      await until(() => server.changes.length == 2);
      expect(server.changes.last['base'], isNot(opened.updatedAt));
    },
  );

  test(
    'an edit from elsewhere keeps its own base, so it can be kept',
    () async {
      await signIn();
      await until(() => store.status.value.loaded);
      final opened = store.entry('one')!;
      server.put('one', 'Changed on the web');
      store.saveEntry(opened.copyWith(body: 'Changed here'));
      await until(() => server.changes.length == 1);
      expect(server.changes.single['base'], opened.updatedAt);
    },
  );

  test('the server’s copy never overwrites what isn’t sent yet', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server.onChange = (_) async {
      server.onChange = null;
      // Written while the first save is on its way.
      store.saveEntry(store.entry('one')!.copyWith(body: 'Second thought'));
    };
    store.saveEntry(store.entry('one')!.copyWith(body: 'First thought'));
    await store.refresh();
    await until(() => store.status.value.unsent == 0);
    expect(store.entry('one')!.body, 'Second thought');
    expect(server.entries['one']!['body'], 'Second thought');
  });

  test('text for an entry deleted elsewhere goes to a new one', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server
      ..trashed.add('one')
      ..entries.remove('one');
    store.saveEntry(store.entry('one')!.copyWith(body: 'Must not be lost'));
    await until(() => problems.isNotEmpty);
    await until(() => store.entries.any((e) => e.body == 'Must not be lost'));
    await until(() => store.status.value.unsent == 0);
    expect(server.changes.single['id'], isNot('one'));
    expect(server.changes.single['at'], '2026-12-26T21:00:00');
  });

  test('a refused change is dropped, reported and undone', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server.refuse['setMood'] = 400;
    store.setMood('one', Mood.values.first);
    await until(() => problems.isNotEmpty);
    expect(problems.single, 'No, thanks');
    await until(() => store.entry('one')!.mood == null);
    expect(store.status.value.unsent, 0);
  });

  test('a session that ends keeps the unsent changes', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server.sessionAlive = false;
    store.saveEntry(fresh('two', 'Still here'));
    await until(() => !store.signedIn);
    expect(store.status.value.unsent, 1);
    await signIn();
    await until(() => server.entries.containsKey('two'));
    expect(server.entries['two']!['body'], 'Still here');
  });

  test('another account starts with nothing from the last one', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    server.sessionAlive = false;
    store.saveEntry(fresh('two', 'Private'));
    await until(() => !store.signedIn);
    server
      ..user = 'user-2'
      ..entries.clear();
    await signIn();
    await until(() => store.status.value.loaded);
    expect(store.entries, isEmpty);
    expect(server.changes, isEmpty);
  });

  test('signing out leaves nothing on the phone', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    await sync.photo('p1', thumb: true);
    await store.signOut();
    expect(store.signedIn, isFalse);
    expect(store.entries, isEmpty);
    expect(vault.value, isNull);
    final left = dir.listSync(recursive: true).whereType<File>();
    expect(left.map((f) => f.path), isEmpty);
  });

  test('a photo uploads, then goes by the server’s id', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    await sync.uploadPhoto(
      'one',
      'local',
      PreparedPhoto(
        hash: 'abc',
        width: 4,
        height: 3,
        display: Uint8List.fromList([9]),
        thumb: Uint8List.fromList([8]),
      ),
    );
    await until(() => store.status.value.unsent == 0);
    expect(server.photosSent, 2);
    // Shown from the phone, without fetching it back.
    server.offline = true;
    expect(await sync.photo('server-photo', thumb: false), [9]);
  });

  test('pictures are fetched without the session, and only once', () async {
    await signIn();
    await until(() => store.status.value.loaded);
    expect(await sync.photo('p1', thumb: true), [1, 2, 3]);
    final asked = server.requests.where((r) => r.url.path == '/storage/x');
    expect(asked.single.headers.containsKey('cookie'), isFalse);
    await sync.photo('p1', thumb: true);
    expect(asked, hasLength(1));
    expect(() => sync.photo('../../x', thumb: true), throwsFormatException);
  });
}
