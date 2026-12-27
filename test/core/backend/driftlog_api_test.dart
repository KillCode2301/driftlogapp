import 'package:driftlogapp/core/backend/driftlog_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_server.dart';

void main() {
  test('the session outlives a restart, but only for its own server', () async {
    final server = FakeServer();
    final vault = MemoryVault();
    Future<DriftlogApi> open(String url) async {
      final api = DriftlogApi(
        Uri.parse(url),
        vault: vault,
        client: server.client,
      );
      await api.restore();
      return api;
    }

    final first = await open('https://journal.test');
    expect(await first.signIn('a@example.com', 'long-enough'), 'user-1');
    expect((await open('https://journal.test')).hasSession, isTrue);
    expect((await open('https://other.test')).hasSession, isFalse);

    // The auth service only takes requests that say where they're from.
    expect(server.requests.first.headers['origin'], 'https://journal.test');
  });

  test('knows an unchanged journal, and an ended session', () async {
    final server = FakeServer()..put('one', 'Naïve café ☕');
    final api = DriftlogApi(
      Uri.parse('https://journal.test'),
      vault: MemoryVault(),
      client: server.client,
    );
    await api.signIn('a@example.com', 'long-enough');
    final res = (await api.journal(null))!;
    expect((res.json['entries']! as List).single['body'], 'Naïve café ☕');
    expect(await api.journal(res.etag), isNull);
    expect(await api.sessionAlive(), isTrue);
    server.sessionAlive = false;
    expect(await api.sessionAlive(), isFalse);
  });

  test('tells errors that pass from ones that don’t', () {
    expect(const ApiException(400, '').permanent, isTrue);
    for (final status in [401, 408, 429, 500, 503]) {
      expect(ApiException(status, '').permanent, isFalse);
    }
  });
}
