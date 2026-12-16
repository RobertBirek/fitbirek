import 'dart:async';
import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitbirek_training/core/database/app_database.dart';
import 'package:fitbirek_training/core/services/backup_service.dart';
import 'package:fitbirek_training/core/sync/sync_service.dart';
import 'package:fitbirek_training/features/workout/data/workout_repository.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'sync_service_test.dart' show FakeSyncApi;

class _DelayedPull extends FakeSyncApi {
  final entered = Completer<void>();
  final release = Completer<void>();
  final uploaded = Completer<void>();

  @override
  Future<Map<String, dynamic>> pull(int cursor) async {
    if (!entered.isCompleted) {
      entered.complete();
      await release.future;
    } else if (requests.isNotEmpty && !uploaded.isCompleted) {
      uploaded.complete();
    }
    return super.pull(cursor);
  }
}

void main() {
  group('account sync', _accountTests);
  _migrationTests();
}

void _accountTests() {
  late AppDatabase db;
  late SyncService sync;
  late _DelayedPull api;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    api = _DelayedPull();
    sync = SyncService(db, api);
    await sync.bindAccount('owner');
  });
  tearDown(() async {
    if (!api.release.isCompleted) api.release.complete();
    await sync.stop();
    sync.dispose();
    await db.close();
  });

  test('online during first failed push schedules a single retry', () async {
    final events = StreamController<void>.broadcast(sync: true);
    addTearDown(events.close);
    sync.dispose();
    sync = SyncService(db, api, reconnects: events.stream);
    await sync.bindAccount('owner');
    await WorkoutRepository(db).startSession();
    api.onPush = (_) async {
      events.add(null);
      api.onPush = null;
      throw Exception('network interrupted');
    };
    api.release.complete();
    sync.start();
    await api.entered.future.timeout(const Duration(seconds: 2));
    expect(api.requests, hasLength(2));
  });

  test(
    'commit during pull gets a second pass without waiting 15 seconds',
    () async {
      sync.start();
      await api.entered.future;
      await WorkoutRepository(db).startSession();
      api.release.complete();
      await api.uploaded.future.timeout(const Duration(seconds: 2));
      expect(api.requests.single, hasLength(1));
      expect(await db.syncDao.pendingOperations(), isEmpty);
    },
  );

  test('manual retry bypasses backoff and success resets the delay', () async {
    await WorkoutRepository(db).startSession();
    api.onPush = (_) async => throw Exception('offline');
    api.release.complete();
    sync.start();
    for (final seconds in [15, 30, 60, 120, 300, 300]) {
      await sync.synchronize();
      expect(sync.retryDelay, Duration(seconds: seconds));
      expect(sync.nextRetryAt, isNotNull);
    }
    expect(api.requests.map((b) => b.single.operationId).toSet(), hasLength(1));
    api.onPush = null;
    await sync.synchronize();
    expect(sync.retryDelay, const Duration(seconds: 15));
    expect(sync.lastSuccessAt, isNotNull);
    await sync.stop();
    expect(sync.nextRetryAt, isNull);
    expect(sync.lastSuccessAt, isNull);
  });

  test(
    'online event retries failed request immediately and detaches on stop',
    () async {
      final events = StreamController<void>.broadcast();
      addTearDown(events.close);
      sync.dispose();
      sync = SyncService(db, api, reconnects: events.stream);
      await sync.bindAccount('owner');
      await WorkoutRepository(db).startSession();
      api.onPush = (_) async => throw Exception('offline');
      sync.start();
      await sync.synchronize();
      api.onPush = null;
      api.release.complete();
      events.add(null);
      await api.entered.future.timeout(const Duration(seconds: 2));
      await sync.stop();
      expect(await db.syncDao.pendingOperations(), isEmpty);
      expect(events.hasListener, isFalse);
    },
  );

  test('10k queued changes drain in exactly 100 ordered pages', () async {
    await db.customStatement('''
      WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<10000)
      INSERT INTO sync_outbox(operation_id,entity_type,entity_id,base_version,payload_json)
      SELECT 'op'||i,'mood','m'||i,0,'{}' FROM n
    ''');
    final seen = <String>{};
    for (var batch = 0; batch < 100; batch++) {
      await db.transaction(() async {
        final page = await db.syncDao.dispatchBatch({});
        expect(page, hasLength(100));
        expect(page.first.entityId, 'm${batch * 100 + 1}');
        final ids = page.map((op) => op.operationId);
        seen.addAll(ids);
        await (db.delete(
          db.syncOutbox,
        )..where((o) => o.operationId.isIn(ids))).go();
      });
    }
    expect(seen, hasLength(10000));
    expect(await db.syncDao.dispatchBatch({}), isEmpty);
  });

  test(
    'first batch skips held prefix and defers decoding of later payloads',
    () async {
      await db.customStatement('''
      WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<10000)
      INSERT INTO sync_outbox(operation_id,entity_type,entity_id,base_version,payload_json)
      SELECT 'op'||i,'mood','m'||i,0,CASE WHEN i=10000 THEN 'broken' ELSE '{}' END FROM n
    ''');
      await db.customStatement('''
      WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<110)
      INSERT INTO sync_deferred_records(entity_type,entity_id,version,record_json)
      SELECT '_syncPushHold','op'||i,1,'{"accountId":"owner","key":"mood:m'||i||'"}' FROM n
    ''');
      await WorkoutRepository(db).startSession();
      api.onPush = (_) async => throw Exception('network unavailable');
      await sync.synchronize();
      expect(api.requests.single, hasLength(100));
      expect(api.requests.single.first.entityType.name, 'workoutSession');
      expect(api.requests.single[1].entityId, 'm111');
      expect(api.requests.single.last.entityId, 'm209');
      expect(
        (await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM sync_outbox WHERE attempted=1',
                )
                .getSingle())
            .read<int>('n'),
        100,
      );
    },
  );

  test(
    'restore saves only the previous account snapshot, never exports it recursively',
    () async {
      final service = BackupService(db);
      final empty = await service.exportToBytes();
      await WorkoutRepository(db).startSession();
      expect((await service.importFromBytes(empty)).success, isTrue);
      final row = await db
          .customSelect('SELECT * FROM restore_snapshots')
          .getSingle();
      expect(row.data['account_id'], 'owner');
      final saved = jsonDecode(utf8.decode(row.data['archive'] as List<int>));
      expect(saved['data']['workoutSessions'], hasLength(1));
      expect(await service.restorePoint('other'), isNull);
      final stale = (await service.restorePoint('owner'))!.archive;
      final current = jsonDecode(utf8.decode(await service.exportToBytes()));
      expect(current['data']['workoutSessions'], isEmpty);
      expect(current['data']['syncRecovery']['deferredRecords'], isEmpty);
      expect((await service.importFromBytes(empty)).success, isTrue);
      expect((await service.restoreLocal('owner', stale)).success, isFalse);
      expect((await service.restoreLocal('other', stale)).success, isFalse);
      expect(
        await db.customSelect('SELECT * FROM restore_snapshots').get(),
        hasLength(1),
      );
      await db.syncDao.lockOfflineAccess();
      expect(await service.restorePoint('owner'), isNull);
      expect((await service.importFromBytes(empty)).success, isFalse);
    },
  );

  test(
    'storage failure blocks destructive restore and its outbox writes',
    () async {
      final service = BackupService(db);
      final empty = await service.exportToBytes();
      await WorkoutRepository(db).startSession();
      final before = await db.select(db.syncOutbox).get();
      await db.customStatement(
        '''CREATE TRIGGER reject_snapshot BEFORE INSERT ON restore_snapshots
      BEGIN SELECT RAISE(ABORT, 'disk full'); END''',
      );
      expect((await service.importFromBytes(empty)).success, isFalse);
      expect(
        (await db.select(db.workoutSessions).getSingle()).deletedAtUtc,
        isNull,
      );
      expect(await db.select(db.syncOutbox).get(), before);
    },
  );
}

void _migrationTests() {
  test(
    'existing v16 history gains an indexed lookup without changing queued bytes',
    () async {
      final raw = sqlite.sqlite3.openInMemory();
      final original = AppDatabase.forTesting(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      );
      await WorkoutRepository(original).startSession();
      await original.customStatement('UPDATE sync_outbox SET attempted=1');
      final queued = await original.select(original.syncOutbox).getSingle();
      await original.close();
      raw.execute('DROP INDEX IF EXISTS sets_live_session');
      final reopened = AppDatabase.forTesting(NativeDatabase.opened(raw));
      addTearDown(reopened.close);
      expect(await reopened.select(reopened.syncOutbox).getSingle(), queued);
      expect(raw.userVersion, 16);
      final plan = raw.select(
        'EXPLAIN QUERY PLAN SELECT * FROM sets_log WHERE sesja_id=? AND deleted_at_utc IS NULL',
        [1],
      );
      expect(
        plan.single['detail'],
        contains('SEARCH sets_log USING INDEX sets_live_session'),
      );
    },
  );

  test(
    'v15 upgrade preserves attempted bytes and adds snapshot storage',
    () async {
      final raw = sqlite.sqlite3.openInMemory();
      var old = AppDatabase.forTesting(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      );
      await WorkoutRepository(old).startSession();
      await old.customStatement('UPDATE sync_outbox SET attempted=1');
      final before = await old.select(old.syncOutbox).getSingle();
      await old.close();
      raw.execute('DROP TABLE IF EXISTS restore_snapshots');
      raw.execute('DROP INDEX IF EXISTS outbox_dispatch');
      raw.execute('DROP INDEX IF EXISTS outbox_entity');
      raw.userVersion = 15;
      old = AppDatabase.forTesting(NativeDatabase.opened(raw));
      addTearDown(old.close);
      expect(await old.select(old.syncOutbox).getSingle(), before);
      expect(raw.userVersion, 16);
      expect(raw.select('SELECT * FROM restore_snapshots'), isEmpty);
      expect(
        raw.select(
          "SELECT name FROM sqlite_master WHERE name IN ('outbox_dispatch','outbox_entity')",
        ),
        hasLength(2),
      );
    },
  );
}
