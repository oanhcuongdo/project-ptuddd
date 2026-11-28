import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/core/local_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late LocalDatabase localDatabase;

  setUp(() {
    localDatabase = LocalDatabase(databasePath: inMemoryDatabasePath);
  });

  tearDown(() async {
    await localDatabase.close();
  });

  test('creates records and sync queue tables', () async {
    final tables = await (await localDatabase.database).rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = tables.map((row) => row['name']).toSet();

    expect(names, containsAll(['local_records', 'sync_queue']));
  });

  test(
    'clearOwnerData removes only the signed-in owner cache and queue',
    () async {
      await localDatabase.upsertRecord(
        ownerUid: 'account-a',
        entityType: 'habit_log',
        recordId: 'record-a',
        payload: {'note': 'data-a'},
      );
      await localDatabase.upsertRecord(
        ownerUid: 'account-b',
        entityType: 'habit_log',
        recordId: 'record-b',
        payload: {'note': 'data-b'},
      );

      await localDatabase.clearOwnerData('account-a');

      expect(
        await localDatabase.getRecord(
          ownerUid: 'account-a',
          entityType: 'habit_log',
          recordId: 'record-a',
        ),
        isNull,
      );
      expect(
        await localDatabase.getRecord(
          ownerUid: 'account-b',
          entityType: 'habit_log',
          recordId: 'record-b',
        ),
        isNotNull,
      );
      expect(await localDatabase.getPendingChanges('account-a'), isEmpty);
      expect(await localDatabase.getPendingChanges('account-b'), isNotEmpty);
    },
  );

  test('clearOwnerData removes notification cache for the owner', () async {
    final db = await localDatabase.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_dedupe_entries (
        owner_uid TEXT NOT NULL,
        dedupe_key TEXT NOT NULL,
        source TEXT NOT NULL,
        dispatched_at_utc TEXT NOT NULL,
        PRIMARY KEY (owner_uid, dedupe_key)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_runtime_state (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_owner_uid TEXT,
        reminders_enabled INTEGER NOT NULL,
        quiet_hours_start_minute INTEGER,
        quiet_hours_end_minute INTEGER,
        timezone TEXT NOT NULL,
        updated_at_utc TEXT NOT NULL
      )
    ''');
    await db.insert('notification_dedupe_entries', {
      'owner_uid': 'account-a',
      'dedupe_key': 'key-a',
      'source': 'test',
      'dispatched_at_utc': '2026-11-28T00:00:00Z',
    });
    await db.insert('notification_dedupe_entries', {
      'owner_uid': 'account-b',
      'dedupe_key': 'key-b',
      'source': 'test',
      'dispatched_at_utc': '2026-11-28T00:00:00Z',
    });
    await db.insert('notification_runtime_state', {
      'id': 1,
      'active_owner_uid': 'account-a',
      'reminders_enabled': 1,
      'timezone': 'Asia/Ho_Chi_Minh',
      'updated_at_utc': '2026-11-28T00:00:00Z',
    });

    await localDatabase.clearOwnerData('account-a');

    expect(
      await db.query(
        'notification_dedupe_entries',
        where: 'owner_uid = ?',
        whereArgs: ['account-a'],
      ),
      isEmpty,
    );
    expect(
      await db.query(
        'notification_dedupe_entries',
        where: 'owner_uid = ?',
        whereArgs: ['account-b'],
      ),
      isNotEmpty,
    );
    expect(
      await db.query(
        'notification_runtime_state',
        where: 'active_owner_uid = ?',
        whereArgs: ['account-a'],
      ),
      isEmpty,
    );
  });

  test('keeps records and queued changes scoped to their account', () async {
    await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'completed'},
    );

    expect(
      await localDatabase.getRecord(
        ownerUid: 'firebase-user-b',
        entityType: 'habit_log',
        recordId: 'log-1',
      ),
      isNull,
    );
    expect(await localDatabase.getPendingChanges('firebase-user-b'), isEmpty);
    expect(
      await localDatabase.getPendingChanges('firebase-user-a'),
      hasLength(1),
    );
  });

  test(
    'replaying the same operation ID does not duplicate the queue entry',
    () async {
      const operationId = 'c0d8c12d-3a4f-4de5-8b5c-1bbdf1f7f2ef';

      await localDatabase.upsertRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'habit_log',
        recordId: 'log-1',
        payload: {'result': 'completed'},
        operationId: operationId,
      );
      await localDatabase.upsertRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'habit_log',
        recordId: 'log-1',
        payload: {'result': 'completed'},
        operationId: operationId,
      );

      expect(
        await localDatabase.getPendingChanges('firebase-user-a'),
        hasLength(1),
      );
    },
  );

  test('coalesces repeated offline edits into one pending operation', () async {
    await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'started'},
    );
    await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'completed'},
    );

    final pending = await localDatabase.getPendingChanges('firebase-user-a');
    expect(pending, hasLength(1));
    expect(pending.single['payload_json'], jsonEncode({'result': 'completed'}));
  });

  test(
    'removes an unsynced create from the queue when deleted offline',
    () async {
      await localDatabase.upsertRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'habit_log',
        recordId: 'log-1',
        payload: {'result': 'completed'},
      );

      await localDatabase.deleteRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'habit_log',
        recordId: 'log-1',
      );

      expect(await localDatabase.getPendingChanges('firebase-user-a'), isEmpty);
      expect(
        await localDatabase.getRecord(
          ownerUid: 'firebase-user-a',
          entityType: 'habit_log',
          recordId: 'log-1',
        ),
        isNull,
      );
    },
  );

  test('creates a new operation id when a pending payload changes', () async {
    await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'started'},
      operationId: 'c0d8c12d-3a4f-4de5-8b5c-1bbdf1f7f2ef',
    );

    final changedId = await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'completed'},
    );

    final pending = await localDatabase.getPendingChanges('firebase-user-a');
    expect(pending, hasLength(1));
    expect(pending.single['operation_id'], changedId);
    expect(
      pending.single['operation_id'],
      isNot('c0d8c12d-3a4f-4de5-8b5c-1bbdf1f7f2ef'),
    );
  });

  test(
    'uses the stored server version when deleting without baseVersion',
    () async {
      await localDatabase.upsertRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'meal_log',
        recordId: 'meal-1',
        payload: {'meal_name': 'Lunch'},
        baseVersion: 4,
      );

      await localDatabase.deleteRecord(
        ownerUid: 'firebase-user-a',
        entityType: 'meal_log',
        recordId: 'meal-1',
      );

      final pending = await localDatabase.getPendingChanges('firebase-user-a');
      expect(pending, hasLength(1));
      expect(pending.single['operation'], 'delete');
      expect(pending.single['base_version'], 4);
    },
  );

  test('marks synced changes and removes them from the queue', () async {
    final operationId = await localDatabase.upsertRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
      payload: {'result': 'completed'},
    );

    await localDatabase.markSynced(
      ownerUid: 'firebase-user-a',
      operationId: operationId,
      serverVersion: 4,
    );

    expect(await localDatabase.getPendingChanges('firebase-user-a'), isEmpty);
    final record = await localDatabase.getRecord(
      ownerUid: 'firebase-user-a',
      entityType: 'habit_log',
      recordId: 'log-1',
    );
    expect(record?['server_version'], 4);
  });
}
