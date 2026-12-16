import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'connection/connection.dart';
import 'schema_gate.dart';
import 'tables/user_profile_table.dart';
import 'tables/exercises_table.dart';
import 'tables/workout_tables.dart';
import 'tables/mood_table.dart';
import 'tables/measurements_table.dart';
import 'tables/tests_table.dart';
import 'tables/prs_table.dart';
import 'tables/plans_table.dart';
import 'tables/sync_tables.dart';
import 'tables/health_samples_table.dart';

import 'daos/user_profile_dao.dart';
import 'daos/exercises_dao.dart';
import 'daos/workout_dao.dart';
import 'daos/mood_dao.dart';
import 'daos/measurements_dao.dart';
import 'daos/tests_dao.dart';
import 'daos/prs_dao.dart';
import 'daos/plans_dao.dart';
import 'daos/sync_dao.dart';

part 'app_database.g.dart';

/// Główna baza danych aplikacji FitBirek - Drift (SQLite ORM).
/// Zobacz ARCHITECTURE.md - dlaczego Drift a nie Hive.
@DriftDatabase(
  tables: [
    UserProfiles,
    Exercises,
    WorkoutSessions,
    WorkoutDrafts,
    SetsLog,
    MoodEntries,
    Measurements,
    FitnessTestResults,
    PersonalRecords,
    WorkoutPlans,
    SyncState,
    SyncOutbox,
    SyncDeferredRecords,
    RestoreSnapshots,
    ExerciseFavorites,
    HealthSamples,
  ],
  daos: [
    UserProfileDao,
    ExercisesDao,
    WorkoutDao,
    MoodDao,
    MeasurementsDao,
    TestsDao,
    PrsDao,
    PlansDao,
    SyncDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(guardDatabaseSchema(openConnection()));

  // Konstruktor testowy - pozwala wstrzyknąć własne połączenie (np. in-memory).
  AppDatabase.forTesting(QueryExecutor executor)
    : super(guardDatabaseSchema(executor));

  @override
  int get schemaVersion => 16;

  Future<void> _indexOutbox() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS outbox_dispatch ON sync_outbox '
      '(entity_type, attempted DESC, created_at_utc)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS outbox_entity ON sync_outbox '
      '(entity_type, entity_id)',
    );
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Optional query accelerator, no change to stored rows or the v16 contract.
    // Existing v16 clients (including the fallback) can use the same database.
    beforeOpen: (_) => customStatement(
      'CREATE INDEX IF NOT EXISTS sets_live_session ON sets_log(sesja_id) '
      'WHERE deleted_at_utc IS NULL',
    ),
    onCreate: (m) async {
      await m.createAll();
      await _indexOutbox();
    },
    onUpgrade: (m, from, to) async {
      if (from < 15) {
        await m.addColumn(setsLog, setsLog.setRole);
        await m.addColumn(userProfiles, userProfiles.trainingProgramsJson);
      }
      if (from < 14) {
        await m.addColumn(userProfiles, userProfiles.fitnessProtocolsJson);
        await m.addColumn(
          fitnessTestResults,
          fitnessTestResults.customProtocolJson,
        );
      }
      if (from < 13) {
        await m.addColumn(userProfiles, userProfiles.weeklyScheduleJson);
      }
      if (from < 12) {
        await m.addColumn(userProfiles, userProfiles.filterPresetsJson);
        await m.addColumn(userProfiles, userProfiles.exerciseVariantsJson);
        await m.addColumn(setsLog, setsLog.variantId);
        await m.addColumn(setsLog, setsLog.variantLabel);
        await m.addColumn(personalRecords, personalRecords.variantId);
        await m.addColumn(personalRecords, personalRecords.variantLabel);
      }
      if (from < 11) {
        await m.addColumn(workoutSessions, workoutSessions.guidanceJson);
        await m.createTable(workoutDrafts);
      }
      if (from < 10) {
        await m.addColumn(workoutPlans, workoutPlans.structureJson);
      }
      if (from < 9) await m.addColumn(personalRecords, personalRecords.side);
      if (from < 8) await m.addColumn(setsLog, setsLog.side);
      if (from < 5) await m.createTable(healthSamples);
      if (from < 6) await m.addColumn(syncState, syncState.healthReplayEnabled);
      if (from < 7) await m.addColumn(syncState, syncState.fullCursor);
      if (from == 2) {
        await m.addColumn(syncOutbox, syncOutbox.attempted);
        await m.addColumn(syncOutbox, syncOutbox.preserveLocal);
        await m.addColumn(syncState, syncState.offlineAccess);
      }
      if (from < 4) {
        await m.createTable(syncDeferredRecords);
        // The new full_cursor default 0 replays discarded v3 payloads too.
        // Never reset the legacy cursor: old tabs still own that watermark.
      }
      if (from < 16) {
        await m.createTable(restoreSnapshots);
        await _indexOutbox();
      }
    },
  );
}
