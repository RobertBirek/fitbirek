import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/working_sets.dart';
import '../domain/training_trend.dart';

/// No catalog/profile join: deleted variants and missing exercises retain their
/// historical labels and exact identities. This adapter never writes anything.
class TrainingTrendRepository {
  TrainingTrendRepository(this.db);
  final AppDatabase db;

  JoinedSelectStatement _query(TrendScope? scope) {
    final sets = db.setsLog, sessions = db.workoutSessions;
    final query =
        db.selectOnly(sets).join([
            innerJoin(
              sessions,
              sessions.id.equalsExp(sets.sesjaId),
              useColumns: false,
            ),
          ])
          // Avoid copying guidance JSON and sync metadata for every set.
          ..addColumns([
            sets.cwiczenieId,
            sets.side,
            sets.variantId,
            sets.sesjaId,
            sets.id,
            sessions.dataKoniec,
            sets.numerSerii,
            sets.nazwaCwiczeniaPl,
            sets.variantLabel,
            sets.ciezarKg,
            sets.powtorzenia,
            sets.czasSekund,
            sets.rpe,
          ])
          ..where(
            sessions.dataKoniec.isNotNull() &
                sessions.deletedAtUtc.isNull() &
                sets.deletedAtUtc.isNull() &
                effectiveWorkingSets(sets),
          );
    if (scope != null) {
      query.where(
        sets.cwiczenieId.equals(scope.exerciseId) &
            (scope.side == null
                ? sets.side.isNull()
                : sets.side.equals(scope.side!)) &
            (scope.variantId == null
                ? sets.variantId.isNull()
                : sets.variantId.equals(scope.variantId!)),
      );
    }
    query.orderBy([
      OrderingTerm.asc(sessions.dataKoniec),
      OrderingTerm.asc(sessions.id),
      OrderingTerm.asc(sets.numerSerii),
      OrderingTerm.asc(sets.id),
    ]);
    return query;
  }

  List<TrendRow> _map(List<TypedResult> rows) => rows.map((r) {
    final s = db.setsLog;
    return TrendRow(
      scope: (
        exerciseId: r.read(s.cwiczenieId)!,
        side: r.read(s.side),
        variantId: r.read(s.variantId),
      ),
      sessionId: r.read(s.sesjaId)!,
      setId: r.read(s.id)!,
      endedAt: r.read(db.workoutSessions.dataKoniec)!,
      setNumber: r.read(s.numerSerii)!,
      exerciseName: r.read(s.nazwaCwiczeniaPl)!,
      variantLabel: r.read(s.variantLabel),
      load: r.read(s.ciezarKg),
      reps: r.read(s.powtorzenia),
      seconds: r.read(s.czasSekund),
      rpe: r.read(s.rpe),
    );
  }).toList();
  Future<List<TrendRow>> readHistory({TrendScope? scope}) async =>
      _map(await _query(scope).get());
  Stream<List<TrendRow>> watchHistory() => _query(null).watch().map(_map);
}
