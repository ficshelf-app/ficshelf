import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/domain/sync_reconciler.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/services/sync_remote.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@singleton
class SyncService {
  new(
    this._ficsDao,
    this._shelvesDao,
    SupabaseClient supabase,
    this._errorReporter, [
    this._reconciler = const SyncReconciler(),
  ]) : _remote = SyncRemote(supabase);
  final FicsDao _ficsDao;
  final ShelvesDao _shelvesDao;
  final SyncRemote _remote;
  final ErrorReporter _errorReporter;
  final SyncReconciler _reconciler;

  final ValueNotifier<bool> isSyncing = ValueNotifier(false);
  final lastSyncAt = ValueNotifier<DateTime?>(null);
  final lastError = ValueNotifier<String?>(null);

  static const String _lastSyncAtKey = 'last_sync_at';

  Future<int>? _inFlightSync;
  String? _pendingUserId;
  int _remoteApplyDepth = 0;
  int _generation = 0;

  bool get isApplyingRemoteChanges => _remoteApplyDepth > 0;

  @factoryMethod
  static Future<SyncService> create(
    FicsDao ficsDao,
    ShelvesDao shelvesDao,
    SupabaseClient supabase,
    ErrorReporter errorReporter,
  ) async {
    final instance = SyncService(ficsDao, shelvesDao, supabase, errorReporter);
    await instance.initialize();
    return instance;
  }

  Future<void> initialize() async {
    lastSyncAt.value = await _getLastSyncAt();
  }

  Future<DateTime?> _getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTime = prefs.getString(_lastSyncAtKey);
    return savedTime == null ? null : DateTime.parse(savedTime);
  }

  Future<void> _setLastSyncAt(DateTime? time) async {
    final prefs = await SharedPreferences.getInstance();
    if (time == null) {
      await prefs.remove(_lastSyncAtKey);
      return;
    }

    await prefs.setString(_lastSyncAtKey, time.toIso8601String());
  }

  /// Fences any in-flight sync: a sync that started before this call will
  /// stop applying changes at its next checkpoint (e.g. after a logout or
  /// account switch has wiped local state).
  void abortInFlightSync() {
    _generation++;
  }

  Future<int> sync(String userId) {
    final inFlightSync = _inFlightSync;
    if (inFlightSync != null) {
      _pendingUserId = userId;
      return inFlightSync;
    }

    final future = _runSyncLoop(userId, _generation);
    _inFlightSync = future;
    return future;
  }

  Future<int> _runSyncLoop(String userId, int generation) async {
    isSyncing.value = true;
    lastError.value = null;

    var syncedCount = 0;
    var currentUserId = userId;
    var followUpConsumed = false;

    try {
      while (true) {
        if (generation != _generation) {
          break;
        }

        _pendingUserId = null;
        syncedCount += await _syncOnce(currentUserId, generation);

        final pendingUserId = _pendingUserId;
        if (pendingUserId == null || followUpConsumed) {
          break;
        }

        currentUserId = pendingUserId;
        followUpConsumed = true;
      }

      if (generation != _generation) {
        return 0;
      }

      final now = DateTime.now().toUtc();
      await _setLastSyncAt(now);
      lastSyncAt.value = now;
    } catch (e, stackTrace) {
      _errorReporter.log(e, stackTrace);
      lastError.value = '$e';
      syncedCount = 0;
    } finally {
      _pendingUserId = null;
      _inFlightSync = null;
      isSyncing.value = false;
    }

    return syncedCount;
  }

  Future<int> _syncOnce(String userId, int generation) async {
    final snapshots = await Future.wait<dynamic>([
      _ficsDao.getAllFicsForSync(),
      _shelvesDao.getAllShelvesForSync(),
      _shelvesDao.getAllFicShelvesForSync(),
      _remote.fetchFics(userId),
      _remote.fetchShelves(userId),
      _remote.fetchAssignments(userId),
    ]);

    if (generation != _generation) {
      return 0;
    }

    final localFics = snapshots[0] as List<Fic>;
    final localShelves = snapshots[1] as List<Shelf>;
    final localAssignments = snapshots[2] as List<FicShelf>;
    final remoteFics = snapshots[3] as List<Fic>;
    final remoteShelves = snapshots[4] as List<Shelf>;
    final remoteAssignments = snapshots[5] as List<FicShelf>;

    final ficPlan = _reconciler.reconcile<String, Fic>(
      localByKey: SyncReconciler.mapBy(localFics, (fic) => fic.id),
      remoteByKey: SyncReconciler.mapBy(remoteFics, (fic) => fic.id),
      modifiedAt: (fic) => fic.modifiedAt,
      areEqual: _reconciler.ficsEqual,
    );
    final shelfPlan = _reconciler.reconcile<String, Shelf>(
      localByKey: SyncReconciler.mapBy(localShelves, (shelf) => shelf.id),
      remoteByKey: SyncReconciler.mapBy(remoteShelves, (shelf) => shelf.id),
      modifiedAt: (shelf) => shelf.modifiedAt,
      areEqual: _reconciler.shelvesEqual,
    );

    final localAssignmentsByKey = SyncReconciler.mapBy(
      localAssignments,
      (assignment) => (ficId: assignment.ficId, shelfId: assignment.shelfId),
    );
    final normalizedLocalAssignments = _reconciler.normalizeAssignments(
      localAssignmentsByKey,
      ficPlan.winners,
      shelfPlan.winners,
    );
    final normalizedRemoteAssignments = _reconciler.normalizeAssignments(
      SyncReconciler.mapBy(
        remoteAssignments,
        (assignment) => (ficId: assignment.ficId, shelfId: assignment.shelfId),
      ),
      ficPlan.winners,
      shelfPlan.winners,
    );
    final assignmentPlan = _reconciler.reconcile<FicShelfKey, FicShelf>(
      localByKey: normalizedLocalAssignments,
      remoteByKey: normalizedRemoteAssignments,
      modifiedAt: (assignment) => assignment.modifiedAt,
      areEqual: _reconciler.assignmentsEqual,
    );
    final localAssignmentCorrections = normalizedLocalAssignments.entries
        .where((entry) => localAssignmentsByKey[entry.key] != entry.value)
        .map((entry) => entry.value)
        .toList(growable: false);

    await _remote.pushFics(ficPlan.pushLocal, userId);
    await _remote.pushShelves(shelfPlan.pushLocal, userId);
    await _remote.pushAssignments(
      assignmentPlan.pushLocal
          .where(
            (assignment) =>
                ficPlan.winners.containsKey(assignment.ficId) &&
                shelfPlan.winners.containsKey(assignment.shelfId),
          )
          .toList(growable: false),
      userId,
    );

    if (generation != _generation) {
      return 0;
    }

    await _applyRemoteChanges(() async {
      await _ficsDao.attachedDatabase.transaction(() async {
        if (ficPlan.applyRemote.isNotEmpty) {
          await _ficsDao.batch((batch) {
            batch.insertAll(
              _ficsDao.fics,
              ficPlan.applyRemote.map((fic) => fic.toCompanion(true)),
              mode: .insertOrReplace,
            );
          });
        }

        if (shelfPlan.applyRemote.isNotEmpty) {
          await _shelvesDao.batch((batch) {
            batch.insertAll(
              _shelvesDao.shelves,
              shelfPlan.applyRemote.map((shelf) => shelf.toCompanion(true)),
              mode: .insertOrReplace,
            );
          });
        }

        if (localAssignmentCorrections.isNotEmpty) {
          await _shelvesDao.batch((batch) {
            batch.insertAll(
              _shelvesDao.ficShelves,
              localAssignmentCorrections.map(
                (assignment) => FicShelfCompanion(
                  ficId: Value(assignment.ficId),
                  shelfId: Value(assignment.shelfId),
                  modifiedAt: Value(assignment.modifiedAt),
                  isDeleted: Value(assignment.isDeleted),
                ),
              ),
              mode: .insertOrReplace,
            );
          });
        }

        if (assignmentPlan.applyRemote.isNotEmpty) {
          await _shelvesDao.batch((batch) {
            batch.insertAll(
              _shelvesDao.ficShelves,
              assignmentPlan.applyRemote.map(
                (assignment) => FicShelfCompanion(
                  ficId: Value(assignment.ficId),
                  shelfId: Value(assignment.shelfId),
                  modifiedAt: Value(assignment.modifiedAt),
                  isDeleted: Value(assignment.isDeleted),
                ),
              ),
              mode: .insertOrReplace,
            );
          });
        }
      });
    });

    return ficPlan.changeCount +
        shelfPlan.changeCount +
        assignmentPlan.changeCount +
        localAssignmentCorrections.length;
  }

  Future<T> _applyRemoteChanges<T>(Future<T> Function() action) async {
    _remoteApplyDepth++;
    try {
      return await action();
    } finally {
      _remoteApplyDepth--;
    }
  }

  Future<void> clearSyncState() async {
    await _setLastSyncAt(null);
    lastSyncAt.value = null;
    lastError.value = null;
  }
}
