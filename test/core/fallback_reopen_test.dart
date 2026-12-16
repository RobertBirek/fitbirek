import 'dart:io';

import 'package:drift/native.dart';
import 'package:fitbirek_training/core/database/app_database.dart';
import 'package:fitbirek_training/core/services/backup_service.dart';
import 'package:fitbirek_training/core/sync/sync_service.dart';
import 'package:fitbirek_training/features/workout/data/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_service_test.dart' show FakeSyncApi;

void main() {
  test(
    'fallback preserves snapshot and retries the original attempted operation',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() => dir.delete(recursive: true));
      final file = File(
        Platform.environment['FIT_FIXTURE'] ?? '${dir.path}/db',
      );
      if (!file.existsSync()) {
        final db = AppDatabase.forTesting(NativeDatabase(file));
        final api = FakeSyncApi()
          ..onPush = (_) async => throw Exception('offline');
        final sync = SyncService(db, api);
        await sync.bindAccount('owner');
        final backup = BackupService(db);
        final empty = await backup.exportToBytes();
        expect((await backup.importFromBytes(empty)).success, isTrue);
        await WorkoutRepository(db).startSession();
        await sync.synchronize();
        expect((await db.select(db.syncOutbox).getSingle()).attempted, isTrue);
        sync.dispose();
        await db.close();
        if (Platform.environment.containsKey('FIT_FIXTURE')) return;
      }
      final db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);
      final api = FakeSyncApi();
      final sync = SyncService(db, api);
      addTearDown(sync.dispose);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        ),
        16,
      );
      final before = (await db.syncDao.pendingOperations()).single.toJson();
      final backup = BackupService(db);
      final snapshot = (await backup.restorePoint('owner'))!.archive;
      await sync.bindAccount('owner');
      await sync.synchronize();
      expect(api.requests.single.single.toJson(), before);
      expect(await db.syncDao.pendingOperations(), isEmpty);
      expect((await backup.restorePoint('owner'))!.archive, snapshot);
      expect(await backup.restorePoint('other'), isNull);
    },
  );
}
