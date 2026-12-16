import 'dart:async';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../api/api_client.dart';
import '../database/app_database.dart';
import 'sync_models.dart';
import 'online_events.dart';
import 'sync_store.dart';
import 'sync_quarantine.dart';
import 'user_collections.dart';
import 'dart:convert';

abstract class SyncApi {
  Future<Map<String, dynamic>> push(List<SyncOperation> operations);
  Future<Map<String, dynamic>> pull(int cursor);
}

class HttpSyncApi implements SyncApi {
  HttpSyncApi(this.client);
  final ApiClient client;
  @override
  Future<Map<String, dynamic>> push(List<SyncOperation> operations) async =>
      Map<String, dynamic>.from(
        (await client.post(
              '/api/sync/push',
              data: {'operations': operations.map((o) => o.toJson()).toList()},
            )).data
            as Map,
      );
  @override
  Future<Map<String, dynamic>> pull(int cursor) async =>
      Map<String, dynamic>.from(
        (await client.get(
              '/api/sync/pull?cursor=$cursor&include_health=true',
            )).data
            as Map,
      );
}

enum SyncStatus { idle, syncing, offline, error, conflict, signedOut }

class SyncService extends ChangeNotifier {
  SyncService(
    this.db,
    this.api, {
    this.onUnauthorized,
    this.currentAccountId,
    this.retryInterval = const Duration(seconds: 15),
    this.reconnects,
  }) : store = SyncStore(db);
  final AppDatabase db;
  final SyncApi api;
  final SyncStore store;
  final Future<void> Function()? onUnauthorized;
  final Future<String?> Function()? currentAccountId;
  final Duration retryInterval;
  final Stream<void>? reconnects;
  StreamSubscription<void>? _online;
  SyncStatus status = SyncStatus.idle;
  Future<void>? _running;
  StreamSubscription<dynamic>? _mutations;
  Timer? _retry;
  bool _rerun = false;
  bool _reconnected = false;
  bool _pulling = false;
  int _failures = 0;
  DateTime? lastSuccessAt;
  DateTime? nextRetryAt;
  int heldCount = 0;
  String? _heldProfile;
  bool get canRetryProfile =>
      status == SyncStatus.conflict && _heldProfile != null;
  Duration get retryDelay => switch (_failures) {
    0 || 1 => retryInterval,
    2 => retryInterval * 2,
    3 => retryInterval * 4,
    4 => retryInterval * 8,
    _ => retryInterval * 20,
  };
  bool _enabled = false;
  bool _disposed = false;
  int _generation = 0;
  String? _accountId;
  String? _bindingId;

  Future<void> bindAccount(String accountId) async {
    _generation++;
    _resetSchedule();
    await db.transaction(() async {
      final state = await db.syncDao.readState();
      if (state != null && state.accountId != accountId) {
        throw StateError('Local data belongs to another account');
      }
      if (state == null) {
        await db
            .into(db.syncState)
            .insert(
              SyncStateCompanion.insert(
                id: const Value(1),
                accountId: accountId,
                deviceId: Uuid().v4(),
              ),
            );
      }
      final binding = await db.syncDao.readState();
      _accountId = accountId;
      _bindingId = binding!.deviceId;
    });
    _enabled = true;
  }

  void _resetSchedule() {
    _retry?.cancel();
    _retry = null;
    _rerun = false;
    _reconnected = false;
    _pulling = false;
    _failures = 0;
    nextRetryAt = null;
    lastSuccessAt = null;
    heldCount = 0;
    _heldProfile = null;
  }

  /// Inserts cover both new writes and coalesced replacements. Ignore our
  /// own attempted updates / ACK deletions and never spin on a durable hold.
  void start() {
    _online ??= (reconnects ?? onlineEvents()).listen((_) {
      if (_running != null) {
        _reconnected = true;
      } else if (_failures > 0) {
        unawaited(synchronize());
      }
    });
    _mutations ??= db
        .tableUpdates(
          TableUpdateQuery.onTable(
            db.syncOutbox,
            limitUpdateKind: UpdateKind.insert,
          ),
        )
        .listen((_) {
          if (!_enabled || _disposed) return;
          if (_running == null) {
            if (_failures == 0) unawaited(synchronize());
          } else if (_pulling) {
            _rerun = true;
          }
        });
    unawaited(synchronize());
  }

  Future<void> stop() async {
    _enabled = false;
    final generation = ++_generation;
    _resetSchedule();
    final mutations = _mutations;
    _mutations = null;
    final online = _online;
    _online = null;
    await online?.cancel();
    await mutations?.cancel();
    await _running;
    if (_generation == generation) _setStatus(SyncStatus.signedOut);
  }

  Future<void> synchronize() {
    if (!_enabled || _disposed) return Future.value();
    if (_running != null) return _running!;
    _retry?.cancel();
    nextRetryAt = null;
    final generation = _generation;
    return _running = _run(generation).whenComplete(() {
      _running = null;
      _pulling = false;
      if (!_enabled || _disposed) return;
      if (generation != _generation) {
        if (_mutations != null) unawaited(synchronize());
        return;
      }
      final failed = status == SyncStatus.error || status == SyncStatus.offline;
      _failures = failed ? _failures + 1 : 0;
      if (status == SyncStatus.idle && !_rerun) lastSuccessAt = DateTime.now();
      final again = failed ? _reconnected : _rerun;
      _reconnected = false;
      _rerun = false;
      if (_mutations != null) {
        final delay = again ? Duration.zero : retryDelay;
        if (failed) nextRetryAt = DateTime.now().add(delay);
        _retry = Timer(delay, () => unawaited(synchronize()));
      }
      notifyListeners();
    });
  }

  /// Administrative/user-confirmed recovery after preserving the local backup
  /// and quarantined raw snapshot. A compatible/corrected remote record must
  /// have been pulled first; ordinary synchronize never releases this hold.
  Future<void> retryCurrentProfile(String accountId) async {
    final id = _heldProfile;
    if (id == null || !canRetryProfile) throw StateError('No profile hold');
    await retryProfileCollectionConflict(accountId, id);
    await synchronize();
  }

  Future<void> retryProfileCollectionConflict(
    String accountId,
    String profileId,
  ) async {
    if (!_enabled || _disposed || _running != null) {
      throw StateError('Synchronizacja konta jest niedostępna lub trwa.');
    }
    final generation = _generation;
    await db.transaction(() async {
      Future<void> guard() async {
        await _guard(generation);
        final state = await db.syncDao.readState();
        if (!_enabled ||
            _disposed ||
            generation != _generation ||
            state?.accountId != accountId ||
            state?.offlineAccess != true) {
          throw StateError('Konto zmieniło się lub jest niedostępne.');
        }
      }

      await guard();
      final held = await SyncQuarantine(db, store).heldKeys(accountId);
      if (held.contains('profile:$profileId')) {
        throw StateError('Profil jest objęty dodatkową blokadą.');
      }
      await store.retryHeldProfile(profileId);
      await guard();
    });
    // Still pending, not "fully synchronized" until the new request is ACKed.
    _setStatus(SyncStatus.conflict);
  }

  void _setStatus(SyncStatus value) {
    status = value;
    if (!_disposed) notifyListeners();
  }

  Future<void> _guard(int generation) async {
    final state = await db.syncDao.readState();
    if (!_enabled ||
        _disposed ||
        generation != _generation ||
        state?.offlineAccess != true ||
        state?.accountId != _accountId ||
        state?.deviceId != _bindingId) {
      throw const _BindingChanged();
    }
  }

  Future<void> _run(int generation) async {
    _setStatus(SyncStatus.syncing);
    try {
      await _guard(generation);
      final quarantine = SyncQuarantine(db, store);
      if (currentAccountId != null) {
        final remoteAccount = await currentAccountId!();
        await _guard(generation);
        final bound = await db.syncDao.readState();
        if (generation != _generation) return;
        if (remoteAccount == null || remoteAccount != bound?.accountId) {
          _enabled = false;
          _setStatus(SyncStatus.signedOut);
          await onUnauthorized?.call();
          return;
        }
      }
      var blocked = false;
      // A bounded pass prevents an active writer starving pull indefinitely.
      for (var batch = 0; batch < 100 && _enabled; batch++) {
        final operations = await db.transaction(() async {
          await _guard(generation);
          final heldProfiles = await store.heldProfileIds();
          final held = await quarantine.heldKeys(_accountId!);
          if (held.isNotEmpty) blocked = true;
          if (heldProfiles.isNotEmpty) blocked = true;
          final ops = await db.syncDao.dispatchBatch({
            ...held,
            for (final id in heldProfiles) 'profile:$id',
          });
          if (ops.isNotEmpty) {
            await (db.update(db.syncOutbox)..where(
                  (o) =>
                      o.operationId.isIn(ops.map((op) => op.operationId)) &
                      o.attempted.equals(false),
                ))
                .write(const SyncOutboxCompanion(attempted: Value(true)));
          } else {
            _pulling = true;
          }
          return ops;
        });
        if (operations.isEmpty) break;
        await _guard(generation);
        final response = await api.push(operations);
        await _guard(generation);
        await db.transaction(() async {
          await _guard(generation);
          for (final dynamic ack in response['accepted'] as List) {
            final op = operations.firstWhere(
              (o) => o.operationId == ack['operationId'],
            );
            await (db.delete(
              db.syncOutbox,
            )..where((o) => o.operationId.equals(op.operationId))).go();
            await store.version(
              op.entityType,
              op.entityId,
              ack['version'] as int,
            );
            await store.reconcile(
              op.entityType,
              op.entityId,
              acceptedVersion: ack['version'] as int,
              acceptedOperation: op,
            );
          }
          for (final dynamic conflict in response['conflicts'] as List) {
            if (conflict['kind'] != null) {
              final op = operations.firstWhere(
                (o) => o.operationId == conflict['operationId'],
              );
              await quarantine.hold(_accountId!, op, conflict);
              blocked = true;
              continue;
            }
            final op = operations.firstWhere(
              (o) => o.operationId == conflict['operationId'],
            );
            try {
              // A savepoint restores the attempted request and local state if
              // any branch discovers invalid authority after changing the queue.
              // Database failures escape and still roll back the whole response.
              await db.transaction(() async {
                final raw = conflict['record'];
                if (raw is! Map<String, dynamic>) {
                  throw const InvalidSyncRecord('Invalid CAS record');
                }
                final record = Map<String, dynamic>.from(raw);
                store.validateEnvelope(record);
                if (record['entityType'] != op.entityType.wireName ||
                    record['entityId'] != op.entityId) {
                  throw const InvalidSyncRecord(
                    'CAS identity differs from operation',
                  );
                }
                // Validate ORIGINAL authority before preserveLocal/merge can
                // mask malformed remote scalar fields with local values.
                await store.validateRecord(record);
                if (op.entityType == SyncEntityType.measurement &&
                    !op.payload.containsKey('data') &&
                    record['deletedAt'] != null) {
                  // Omission requires live server authority. Rebasing onto a
                  // tombstone can never satisfy it, even for delete/restore.
                  // Retain the attempted bytes, intent and raw CAS evidence;
                  // the entity-scoped durable hold also withholds successors.
                  await quarantine.hold(_accountId!, op, {
                    ...Map<String, dynamic>.from(conflict as Map),
                    'localHoldReason':
                        'Measurement date omission cannot resolve against a tombstone',
                    'localRecoveryPolicy': 'explicit-authoritative-resolution',
                  });
                  blocked = true;
                  return;
                }
                if (op.entityType == SyncEntityType.profile &&
                    !op.deleted &&
                    record['deletedAt'] == null) {
                  final remote = Map<String, dynamic>.from(
                    record['payload'] as Map,
                  );
                  try {
                    // Validate even when a local NULL/omission or later edit would
                    // bypass merge. Never overwrite an unknown remote extension.
                    for (final key in UserCollections.keys) {
                      if (remote[key] != null) {
                        UserCollections.validate(key, remote[key]);
                      }
                    }
                  } on FormatException {
                    await store.holdProfileConflict(record, op.operationId);
                    blocked = true;
                    return;
                  }
                }
                final later = await db.syncDao.hasSuccessor(op);
                if (op.entityType == SyncEntityType.profile &&
                    later &&
                    !op.deleted &&
                    record['deletedAt'] == null) {
                  final remote = record['payload'] as Map;
                  final local = await store.row(op.entityType, op.entityId);
                  for (final key in ['fitnessProtocols', 'trainingPrograms']) {
                    final raw = local?['${key}Json'] as String?;
                    if (raw != null && remote.containsKey(key)) {
                      try {
                        // Preflight before deleting the definitively rejected
                        // request: valid unpublished forks can defer normally,
                        // but a real same-UUID collision must keep attempted/raw
                        // evidence in the existing explicit profile hold.
                        UserCollections.merge(
                          key,
                          jsonDecode(raw),
                          remote[key],
                        );
                      } on FormatException {
                        await store.holdProfileConflict(record, op.operationId);
                        blocked = true;
                        return;
                      }
                    }
                  }
                }
                final deletedSession =
                    op.entityType == SyncEntityType.workoutSession &&
                    record['deletedAt'] != null &&
                    !op.deleted;
                if (op.entityType == SyncEntityType.profile &&
                    !later &&
                    !op.deleted &&
                    record['deletedAt'] == null) {
                  final local = await store.row(op.entityType, op.entityId);
                  final remote = Map<String, dynamic>.from(
                    record['payload'] as Map,
                  );
                  final merged = Map<String, dynamic>.from(remote);
                  var changed = false;
                  try {
                    for (final key in UserCollections.keys) {
                      final raw = local?['${key}Json'] as String?;
                      if (!{
                            'fitnessProtocols',
                            'trainingPrograms',
                          }.contains(key) &&
                          raw == null &&
                          op.payload.containsKey(key) &&
                          op.payload[key] == null) {
                        merged[key] = null;
                        if (remote[key] != null) changed = true;
                        continue;
                      }
                      if (raw == null) continue;
                      final value = UserCollections.merge(
                        key,
                        jsonDecode(raw),
                        remote[key],
                      );
                      merged[key] = value;
                      if (UserCollections.canonical(value) !=
                          UserCollections.canonical(remote[key])) {
                        changed = true;
                      }
                    }
                  } on FormatException {
                    // A quarantined local extension or an over-limit merge must
                    // not roll back the whole push response and global pull either.
                    await store.holdProfileConflict(record, op.operationId);
                    blocked = true;
                    return;
                  }
                  if (changed || op.preserveLocal) {
                    final payload = changed
                        ? merged
                        : <String, dynamic>{
                            ...op.payload,
                            // Explicit backup scalar restore keeps its existing policy,
                            // but must NEVER replay stale collections over merged data.
                            for (final key in UserCollections.keys)
                              if (merged.containsKey(key)) key: merged[key],
                          };
                    // The attempted operation was definitively rejected. Apply the
                    // server's scalar fields AND merged collections before creating
                    // a fresh immutable operation at the authoritative CAS version.
                    await (db.delete(
                      db.syncOutbox,
                    )..where((o) => o.operationId.equals(op.operationId))).go();
                    await store.apply({...record, 'payload': payload});
                    await db.syncDao.enqueueUpsert(
                      entityType: op.entityType,
                      entityId: op.entityId,
                      baseVersion: record['version'] as int,
                      payload: payload,
                      // Once server scalars were chosen, this is a normal merged
                      // write, not a renewed request to restore older scalars.
                      preserveLocal: op.preserveLocal && !changed,
                    );
                    await store.reconcile(op.entityType, op.entityId);
                    return;
                  }
                }
                await (db.delete(
                  db.syncOutbox,
                )..where((o) => o.operationId.equals(op.operationId))).go();
                final deletedProfile =
                    op.entityType == SyncEntityType.profile &&
                    record['deletedAt'] != null;
                if (op.preserveLocal &&
                    !later &&
                    !deletedSession &&
                    !deletedProfile) {
                  // This request was definitively rejected, so a fresh operation
                  // may carry the explicit restore intent at the observed version.
                  if (op.deleted) {
                    await db.syncDao.enqueueDelete(
                      entityType: op.entityType,
                      entityId: op.entityId,
                      baseVersion: record['version'] as int,
                      payload: op.payload,
                      preserveLocal: true,
                    );
                  } else {
                    await db.syncDao.enqueueUpsert(
                      entityType: op.entityType,
                      entityId: op.entityId,
                      baseVersion: record['version'] as int,
                      payload: op.payload,
                      preserveLocal: true,
                    );
                  }
                }
                await store.apply(record);
                await store.reconcile(op.entityType, op.entityId);
              });
            } on InvalidSyncRecord catch (e) {
              await quarantine.hold(_accountId!, op, {
                ...Map<String, dynamic>.from(conflict as Map),
                'localHoldReason': e.message,
                'localRecoveryPolicy': 'explicit-authoritative-resolution',
              });
              blocked = true;
            }
          }
        });
        if ((response['accepted'] as List).isEmpty &&
            (response['conflicts'] as List).isEmpty) {
          throw const FormatException('Missing push outcomes');
        }
      }
      _pulling = true;
      while (_enabled) {
        await _guard(generation);
        final state = await db.syncDao.readState();
        if (state == null) throw StateError('Missing account binding');
        final page = await api.pull(state.fullCursor);
        await _guard(generation);
        final cursor = page['cursor'] as int;
        final changes = page['changes'] as List;
        if (cursor < state.fullCursor ||
            (changes.isNotEmpty && cursor <= state.fullCursor)) {
          throw const FormatException('Invalid cursor');
        }
        await db.transaction(() async {
          await _guard(generation);
          // Parents precede children, retaining version order within each type.
          for (final type in SyncEntityType.values) {
            for (final dynamic change in changes.where(
              (dynamic c) => c is Map && c['entityType'] == type.wireName,
            )) {
              await quarantine.apply(
                change,
                _accountId!,
                cursor,
                changes.indexOf(change),
              );
            }
          }
          for (final dynamic change in changes) {
            if (change is! Map ||
                !SyncEntityType.values.any(
                  (t) => t.wireName == change['entityType'],
                )) {
              await quarantine.apply(
                change,
                _accountId!,
                cursor,
                changes.indexOf(change),
              );
            }
          }
          final unrecovered = await quarantine.recover(_accountId!);
          final held = await quarantine.heldKeys(_accountId!);
          final profiles = await store.heldProfileIds();
          blocked = unrecovered || held.isNotEmpty || profiles.isNotEmpty;
          await db
              .update(db.syncState)
              .write(SyncStateCompanion(fullCursor: Value(cursor)));
          await _guard(generation);
          heldCount = {
            ...held,
            for (final id in profiles) 'profile:$id',
          }.length;
          _heldProfile =
              profiles.length == 1 &&
                  !held.contains('profile:${profiles.single}')
              ? profiles.single
              : null;
        });
        if (changes.length < 500) break;
      }
      _setStatus(blocked ? SyncStatus.conflict : SyncStatus.idle);
    } on _BindingChanged {
      if (generation != _generation) return;
      _enabled = false;
      _setStatus(SyncStatus.signedOut);
    } on DioException catch (e) {
      if (generation != _generation) return;
      try {
        await _guard(generation);
      } on _BindingChanged {
        _enabled = false;
        _setStatus(SyncStatus.signedOut);
        return;
      }
      if (e.response?.statusCode == 401) {
        _enabled = false;
        _setStatus(SyncStatus.signedOut);
        await onUnauthorized?.call();
      } else {
        _setStatus(e.response == null ? SyncStatus.offline : SyncStatus.error);
      }
    } catch (_) {
      if (generation != _generation) return;
      try {
        await _guard(generation);
      } on _BindingChanged {
        _enabled = false;
        _setStatus(SyncStatus.signedOut);
        return;
      }
      _setStatus(SyncStatus.error);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _enabled = false;
    _generation++;
    _resetSchedule();
    unawaited(_mutations?.cancel());
    unawaited(_online?.cancel());
    super.dispose();
  }
}

class _BindingChanged implements Exception {
  const _BindingChanged();
}
