import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/core/local_database.dart';
import 'package:healthylife/core/privacy_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('exportMyData parses Map RPC result and includes ownerUid', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'local-test-key',
    );
    server.listen((request) async {
      await utf8.decoder.bind(request).join();
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'profile': {'display_name': 'Account A'},
          'habits': [
            {'title': 'Drink water'},
          ],
        }),
      );
      await request.response.close();
    });
    addTearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    final service = PrivacyService(
      client: client,
      localDatabase: null,
      currentOwnerUid: () => 'account-a',
    );

    final json = await service.exportMyData();
    final payload = jsonDecode(json) as Map<String, dynamic>;

    expect(payload['ownerUid'], 'account-a');
    expect(payload['data']['profile']['display_name'], 'Account A');
  });

  test('exportMyData reports offline transport errors', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    final client = SupabaseClient('http://127.0.0.1:$port', 'local-test-key');
    addTearDown(client.dispose);

    final service = PrivacyService(
      client: client,
      localDatabase: null,
      currentOwnerUid: () => 'account-a',
    );

    await expectLater(
      service.exportMyData(),
      throwsA(
        isA<PrivacyException>().having(
          (error) => error.failure,
          'failure',
          PrivacyFailure.offline,
        ),
      ),
    );
  });

  test('deleteMyData does not clear local DB before cloud deletion', () async {
    final localDatabase = _TrackingLocalDatabase();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    final client = SupabaseClient('http://127.0.0.1:$port', 'local-test-key');
    addTearDown(client.dispose);

    final service = PrivacyService(
      client: client,
      localDatabase: localDatabase,
      currentOwnerUid: () => 'account-a',
    );

    await expectLater(
      service.deleteMyData(),
      throwsA(
        isA<PrivacyException>().having(
          (error) => error.failure,
          'failure',
          PrivacyFailure.offline,
        ),
      ),
    );
    expect(localDatabase.clearCalls, isEmpty);
  });
}

class _TrackingLocalDatabase extends LocalDatabase {
  final clearCalls = <String>[];

  @override
  Future<void> clearOwnerData(String ownerUid) async {
    clearCalls.add(ownerUid);
  }
}
