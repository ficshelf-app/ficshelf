import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/core/network/dto/supabase_fic_shelf.dart';
import 'package:ficshelf/core/network/dto/supabase_shelf.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/services/sync_reconciler.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@singleton
class SyncService {
  final FicsDao _ficsDao;
  final ShelvesDao _shelvesDao;
  final SupabaseClient _supabase;
  final ErrorReporter _errorReporter;
  final SyncReconciler _reconciler;

  final isSyncing = ValueNotifier(false);
  final lastSyncAt = ValueNotifier<DateTime?>(null);
  final lastError = ValueNotifier<String?>(null);

  // ponytail: cache SharedPreferences instance, reused by _getLastSyncAt / _setLastSyncAt
  Future<SharedPreferences>? _prefs;

  static const String _lastSyncAtKey = 'last_sync_at';

  Future<int>? _inFlightSync;
  String? _pendingUserId;
  int _remoteApplyDepth = 0;
  int _generation = 0;

  SyncService(
    this._ficsDao,
    this._shelvesDao,
    this._supabase,
    this._errorReporter, [
    this._reconciler = const SyncReconciler(),
  ]);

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
    final prefs = await (_prefs ??= SharedPreferences.getInstance());
    final savedTime = prefs.getString(_lastSyncAtKey);
    return savedTime == null ? null : DateTime.parse(savedTime);
  }

  Future<void> _setLastSyncAt(DateTime? time) async {
    final prefs = await (_prefs ??= SharedPreferences.getInstance());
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
      _fetchRemoteFics(userId),
      _fetchRemoteShelves(userId),
      _fetchRemoteAssignments(userId),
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

    await _pushLocalFics(ficPlan.pushLocal, userId);
    await _pushLocalShelves(shelfPlan.pushLocal, userId);
    await _pushLocalAssignments(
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

  Future<List<Fic>> _fetchRemoteFics(String userId) async {
    final response = await _supabase.from('fics').select().eq('user_id', userId);
    return response.map((json) => SupabaseFic.fromJson(json).toFic()).toList(growable: false);
  }

  Future<List<Shelf>> _fetchRemoteShelves(String userId) async {
    final response = await _supabase.from('shelves').select().eq('user_id', userId);
    return response.map((json) => SupabaseShelf.fromJson(json).toShelf()).toList(growable: false);
  }

  Future<List<FicShelf>> _fetchRemoteAssignments(String userId) async {
    final response = await _supabase.from('fic_shelves').select().eq('user_id', userId);
    return response
        .map((json) => SupabaseFicShelf.fromJson(json).toFicShelf())
        .toList(growable: false);
  }

  Future<void> _pushLocalFics(List<Fic> fics, String userId) async {
    if (fics.isEmpty) {
      return;
    }

    await _supabase
        .from('fics')
        .upsert(fics.map((fic) => SupabaseFic.fromFic(fic, userId).toJson()).toList());
  }

  Future<void> _pushLocalShelves(List<Shelf> shelves, String userId) async {
    if (shelves.isEmpty) {
      return;
    }

    await _supabase
        .from('shelves')
        .upsert(shelves.map((shelf) => SupabaseShelf.fromShelf(shelf, userId).toJson()).toList());
  }

  Future<void> _pushLocalAssignments(List<FicShelf> assignments, String userId) async {
    if (assignments.isEmpty) {
      return;
    }

    await _supabase
        .from('fic_shelves')
        .upsert(
          assignments
              .map((assignment) => SupabaseFicShelf.fromFicShelf(assignment, userId).toJson())
              .toList(),
        );
  }

  Future<T> _applyRemoteChanges<T>(Future<T> Function() action) async {
    _remoteApplyDepth++;
    try {
      return await action();
    } finally {
      _remoteApplyDepth--;
    }
  }

  Future<void> deleteAllFics() async {
    await _supabase.from('fics').delete().eq('user_id', _supabase.auth.currentUser!.id);
    await _ficsDao.deleteAllFics();
  }

  Future<void> permanentlyDeleteFic(String ficId) async {
    await _supabase
        .from('fics')
        .delete()
        .eq('id', ficId)
        .eq('user_id', _supabase.auth.currentUser!.id);
    await _ficsDao.permanentlyDeleteFic(ficId);
  }

  Future<void> permanentlyDeleteAllDeleted() async {
    await _supabase.from('fics').delete().eq('is_deleted', true);
    await _ficsDao.permanentlyDeleteAllDeleted();
  }

  Future<void> clearSyncState() async {
    await _setLastSyncAt(null);
    lastSyncAt.value = null;
    lastError.value = null;
  }
}
