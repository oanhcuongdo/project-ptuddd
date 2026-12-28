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
    Map<String, dynamic>? params;
    server.listen((request) async {
      params = jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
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
      expectedOwnerUid: 'account-a',
      currentOwnerUid: () => 'account-a',
    );

    final json = await service.exportMyData();
    final payload = jsonDecode(json) as Map<String, dynamic>;

    expect(payload['ownerUid'], 'account-a');
    expect(params, {'p_expected_owner_uid': 'account-a'});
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
      expectedOwnerUid: 'account-a',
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
      expectedOwnerUid: 'account-a',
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

  test('deleteMyData stops if the account changes after cloud validation', () async {
    final localDatabase = _TrackingLocalDatabase();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'local-test-key',
    );
    addTearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });
    var currentOwner = 'account-a';
    final requests = <String>[];
    Map<String, dynamic>? validationParams;
    server.listen((request) async {
      requests.add(request.uri.path);
      validationParams = jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
      currentOwner = 'account-b';
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'owner_uid': 'account-a'}));
      await request.response.close();
    });
    final service = PrivacyService(
      client: client,
      localDatabase: localDatabase,
      expectedOwnerUid: 'account-a',
      currentOwnerUid: () => currentOwner,
    );

    await expectLater(service.deleteMyData(), throwsA(isA<PrivacyException>()));
    expect(requests, ['/rest/v1/rpc/delete_my_data']);
    expect(validationParams, {
      'p_expected_owner_uid': 'account-a',
      'p_validate_only': true,
    });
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
