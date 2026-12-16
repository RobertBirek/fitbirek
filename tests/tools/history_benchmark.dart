// flutter test tests/tools/history_benchmark.dart -r expanded
import 'dart:convert';
import 'dart:io';
import 'package:fitbirek_training/features/exercises/domain/exercise_filter_engine.dart';
import 'package:fitbirek_training/features/planner/domain/structured_plan.dart';
import 'package:fitbirek_training/features/workout/domain/workout_guidance.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fitbirek_training/core/database/app_database.dart';
import 'package:fitbirek_training/core/providers/database_provider.dart';
import 'package:fitbirek_training/features/progress/trends/data/training_trend_repository.dart';
import 'package:fitbirek_training/features/workout/presentation/pages/workout_home_page.dart';
import 'package:fitbirek_training/features/workout/presentation/widgets/session_progress_text.dart';

Future<AppDatabase> history() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  final plan = StructuredPlan(
    criteria: const ExerciseFilters(),
    budgetSeconds: 1800,
    warnings: [],
    blocks: [
      for (var i = 1; i <= 5; i++)
        PlanBlock(
          exerciseId: 'cw00$i',
          section: PlanSection.main,
          prescription: const PlanPrescription(
            tracking: 'reps',
            sets: 2,
            reps: 10,
            workSeconds: 30,
            restSeconds: 30,
            transitionSeconds: 15,
          ),
        ),
    ],
  );
  await db.customStatement(
    '''
    WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<1000)
    INSERT INTO workout_sessions(sync_id,updated_at_utc,data_start,data_koniec,guidance_json)
    SELECT 's'||i,0,1600000000+i*86400,1600003600+i*86400,
      ? FROM n
  ''',
    [jsonEncode(WorkoutGuidance.start(plan).toJson())],
  );
  await db.customStatement('''
    WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<10)
    INSERT INTO sets_log(sync_id,updated_at_utc,sesja_id,cwiczenie_id,nazwa_cwiczenia_pl,numer_serii,ciezar_kg,powtorzenia)
    SELECT 'set'||id||'-'||i,0,id,'cw00'||((i+1)/2),'Test',1+(i-1)%2,42,8 FROM workout_sessions,n
  ''');
  return db;
}

void main() {
  test('trend read, 10000 sets', () async {
    final repo = TrainingTrendRepository(await history());
    for (var i = 0; i < 6; i++) {
      final sw = Stopwatch()..start();
      final rows = await repo.readHistory();
      sw.stop();
      expect(rows, hasLength(10000));
      expect(rows.last.sessionId, 1000);
      expect(rows.last.load, 42);
      expect(rows.last.reps, 8);
      debugPrint(
        'trend $i: ${sw.elapsedMilliseconds} ms, peak RSS ${ProcessInfo.maxRss}',
      );
    }
  });
  testWidgets('open history, 1000 sessions', (tester) async {
    await initializeDateFormatting('pl_PL');
    final db = await history();
    for (var i = 0; i < 6; i++) {
      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const MaterialApp(home: WorkoutHomePage()),
        ),
      );
      await tester.pumpAndSettle();
      sw.stop();
      expect(find.byType(SessionProgressText), findsWidgets);
      debugPrint('open $i: ${sw.elapsedMilliseconds} ms');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    }
  });
}
