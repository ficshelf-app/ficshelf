import 'dart:async';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/domain/sync_reconciler.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/services/sync_remote.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@Environment(appEnvironment)
@singleton
class SyncService {
  new(
    this._ficsDao,
    this._shelvesDao,
    this._milestonesDao,
    SupabaseClient supabase,
    this._errorReporter,
  ) : _remote = SyncRemote(supabase);
  final FicsDao _ficsDao;
  final ShelvesDao _shelvesDao;
  final MilestonesDao _milestonesDao;
  final SyncRemote _remote;
  final ErrorReporter _errorReporter;

  final ValueNotifier<bool> isSyncing = ValueNotifier(false);
  final lastSyncAt = ValueNotifier<DateTime?>(null);
  final lastError = ValueNotifier<String?>(null);

  static const String _lastSyncAtKey = 'last_sync_at';

  Future<int>? _inFlightSync;
  String? _pendingUserId;
  int _remoteApplyDepth = 0;
  int _generation = 0;

  bool get isApplyingRemoteChanges => _remoteApplyDepth > 0;

  @postConstruct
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
      lastError.value = userMessage(e);
      syncedCount = 0;
    } finally {
      _pendingUserId = null;
      _inFlightSync = null;
      isSyncing.value = false;
    }

    return syncedCount;
  }

  Future<int> _syncOnce(String userId, int generation) async {
    final (
      localFics,
      localShelves,
      localAssignments,
      remoteFics,
      remoteShelves,
      remoteAssignments,
      localUnlocks,
      remoteUnlocks,
      (localPurges, remotePurges),
    ) = await (
      _ficsDao.getAllFicsForSync(),
      _shelvesDao.getAllShelvesForSync(),
      _shelvesDao.getAllFicShelvesForSync(),
      _remote.fetchFics(userId),
      _remote.fetchShelves(userId),
      _remote.fetchAssignments(userId),
      _milestonesDao.queryUnlocks().get(),
      _remote.fetchMilestoneUnlocks(userId),
      (_ficsDao.getAllPurgesForSync(), _remote.fetchPurges(userId)).wait,
    ).wait;

    if (generation != _generation) {
      return 0;
    }

    final purgePlan = SyncReconciler.reconcile<String, PurgedFic>(
      localByKey: SyncReconciler.mapBy(localPurges, (purged) => purged.ficId),
      remoteByKey: SyncReconciler.mapBy(remotePurges, (purged) => purged.ficId),
      modifiedAt: (purged) => purged.purgedAt,
    );
    final purgedIds = purgePlan.winners.keys.toSet();
    final ficPlan = SyncReconciler.reconcile<String, Fic>(
      localByKey: SyncReconciler.mapBy(
        localFics.where((fic) => !purgedIds.contains(fic.id)),
        (fic) => fic.id,
      ),
      remoteByKey: SyncReconciler.mapBy(
        remoteFics.where((fic) => !purgedIds.contains(fic.id)),
        (fic) => fic.id,
      ),
      modifiedAt: (fic) => fic.modifiedAt,
    );
    final shelfPlan = SyncReconciler.reconcile<String, Shelf>(
      localByKey: SyncReconciler.mapBy(localShelves, (shelf) => shelf.id),
      remoteByKey: SyncReconciler.mapBy(remoteShelves, (shelf) => shelf.id),
      modifiedAt: (shelf) => shelf.modifiedAt,
    );

    FicShelfKey assignmentKey(FicShelf assignment) =>
        (ficId: assignment.ficId, shelfId: assignment.shelfId);
    bool isLive(FicShelf assignment) => !purgedIds.contains(assignment.ficId);
    final localAssignmentsByKey = SyncReconciler.mapBy(
      localAssignments.where(isLive),
      assignmentKey,
    );
    final normalizedLocalAssignments = SyncReconciler.normalizeAssignments(
      localAssignmentsByKey,
      ficPlan.winners,
      shelfPlan.winners,
    );
    final normalizedRemoteAssignments = SyncReconciler.normalizeAssignments(
      SyncReconciler.mapBy(remoteAssignments.where(isLive), assignmentKey),
      ficPlan.winners,
      shelfPlan.winners,
    );
    final assignmentPlan = SyncReconciler.reconcile<FicShelfKey, FicShelf>(
      localByKey: normalizedLocalAssignments,
      remoteByKey: normalizedRemoteAssignments,
      modifiedAt: (assignment) => assignment.modifiedAt,
    );
    final localAssignmentCorrections = normalizedLocalAssignments.entries
        .where((entry) => localAssignmentsByKey[entry.key] != entry.value)
        .map((entry) => entry.value)
        .toList(growable: false);

    final unlockPlan = SyncReconciler.mergeUnlocks(localUnlocks, remoteUnlocks);

    await _remote.pushPurges(purgePlan.pushLocal, userId);
    await _remote.deleteFics(
      remoteFics.map((fic) => fic.id).where(purgedIds.contains).toList(growable: false),
      userId,
    );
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
    await _remote.pushMilestoneUnlocks(unlockPlan.pushLocal, userId);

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

        final assignmentWrites = [...localAssignmentCorrections, ...assignmentPlan.applyRemote];
        if (assignmentWrites.isNotEmpty) {
          await _shelvesDao.batch((batch) {
            batch.insertAll(
              _shelvesDao.ficShelves,
              assignmentWrites.map((assignment) => assignment.toCompanion(true)),
              mode: .insertOrReplace,
            );
          });
        }

        if (unlockPlan.applyRemote.isNotEmpty) {
          await _milestonesDao.batch((batch) {
            batch.insertAll(
              _milestonesDao.milestoneUnlocks,
              unlockPlan.applyRemote.map((unlock) => unlock.toCompanion(true)),
              mode: .insertOrReplace,
            );
          });
        }

        if (purgedIds.isNotEmpty) {
          await _ficsDao.applyPurges(purgePlan.applyRemote);
        }
      });
    });

    return purgePlan.changeCount +
        ficPlan.changeCount +
        shelfPlan.changeCount +
        assignmentPlan.changeCount +
        unlockPlan.changeCount +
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

  /// Remote unlocks are deleted first, on a short leash, so auto-sync cannot
  /// pull them back; fic deletions reach the remote as purge tombstones.
  Future<void> deleteLibrary(String? userId) async {
    if (userId != null) {
      try {
        await _remote.deleteMilestoneUnlocks(userId).timeout(const Duration(seconds: 3));
      } catch (e, stackTrace) {
        _errorReporter.log(e, stackTrace);
      }
    }
    await _ficsDao.deleteAllFics();
  }
}
