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

void main() {
  group('account sync', _accountTests);
  _migrationTests();
}

void _accountTests() {
  late AppDatabase db;
  late SyncService sync;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    sync = SyncService(db, FakeSyncApi());
    await sync.bindAccount('owner');
  });
  tearDown(() async {
    await sync.stop();
    sync.dispose();
    await db.close();
  });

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
