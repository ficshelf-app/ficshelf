import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/models/supabase_fic_shelf.dart';
import 'package:ficshelf/models/supabase_shelf.dart';
import 'package:ficshelf/utils/error_reporter.dart';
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

  final isSyncing = ValueNotifier(false);
  final lastSyncAt = ValueNotifier<DateTime?>(null);

  static const String _lastSyncAtKey = 'last_sync_at';

  Future<int>? _inFlightSync;
  String? _pendingUserId;
  int _remoteApplyDepth = 0;

  SyncService(
    this._ficsDao,
    this._shelvesDao,
    this._supabase,
    this._errorReporter,
  );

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

  Future<int> sync(String userId) {
    final inFlightSync = _inFlightSync;
    if (inFlightSync != null) {
      _pendingUserId = userId;
      return inFlightSync;
    }

    final future = _runSyncLoop(userId);
    _inFlightSync = future;
    return future;
  }

  Future<int> _runSyncLoop(String userId) async {
    isSyncing.value = true;

    var syncedCount = 0;
    var currentUserId = userId;
    var followUpConsumed = false;

    try {
      while (true) {
        _pendingUserId = null;
        syncedCount += await _syncOnce(currentUserId);

        final pendingUserId = _pendingUserId;
        if (pendingUserId == null || followUpConsumed) {
          break;
        }

        currentUserId = pendingUserId;
        followUpConsumed = true;
      }

      final now = DateTime.now().toUtc();
      await _setLastSyncAt(now);
      lastSyncAt.value = now;
    } catch (e, stackTrace) {
      _errorReporter.log(e, stackTrace);
      syncedCount = 0;
    } finally {
      _pendingUserId = null;
      _inFlightSync = null;
      isSyncing.value = false;
    }

    return syncedCount;
  }

  Future<int> _syncOnce(String userId) async {
    final snapshots = await Future.wait<dynamic>([
      _ficsDao.getAllFicsForSync(),
      _shelvesDao.getAllShelvesForSync(),
      _shelvesDao.getAllFicShelvesForSync(),
      _fetchRemoteFics(userId),
      _fetchRemoteShelves(userId),
      _fetchRemoteAssignments(userId),
    ]);

    final localFics = snapshots[0] as List<Fic>;
    final localShelves = snapshots[1] as List<Shelf>;
    final localAssignments = snapshots[2] as List<FicShelf>;
    final remoteFics = snapshots[3] as List<Fic>;
    final remoteShelves = snapshots[4] as List<Shelf>;
    final remoteAssignments = snapshots[5] as List<FicShelf>;

    final ficPlan = _reconcile<String, Fic>(
      localByKey: _mapBy(localFics, (fic) => fic.id),
      remoteByKey: _mapBy(remoteFics, (fic) => fic.id),
      modifiedAt: (fic) => fic.modifiedAt,
      areEqual: _ficsEqual,
    );
    final shelfPlan = _reconcile<String, Shelf>(
      localByKey: _mapBy(localShelves, (shelf) => shelf.id),
      remoteByKey: _mapBy(remoteShelves, (shelf) => shelf.id),
      modifiedAt: (shelf) => shelf.modifiedAt,
      areEqual: _shelvesEqual,
    );

    final localAssignmentsByKey = _mapBy(
      localAssignments,
      (assignment) => _FicShelfKey.fromAssignment(assignment),
    );
    final normalizedLocalAssignments = _normalizeAssignments(
      localAssignmentsByKey,
      ficPlan.winners,
      shelfPlan.winners,
    );
    final normalizedRemoteAssignments = _normalizeAssignments(
      _mapBy(
        remoteAssignments,
        (assignment) => _FicShelfKey.fromAssignment(assignment),
      ),
      ficPlan.winners,
      shelfPlan.winners,
    );
    final assignmentPlan = _reconcile<_FicShelfKey, FicShelf>(
      localByKey: normalizedLocalAssignments,
      remoteByKey: normalizedRemoteAssignments,
      modifiedAt: (assignment) => assignment.modifiedAt,
      areEqual: _assignmentsEqual,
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
                _parentsExist(assignment, ficPlan.winners, shelfPlan.winners),
          )
          .toList(growable: false),
      userId,
    );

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
    final response = await _supabase
        .from('fics')
        .select()
        .eq('user_id', userId);
    return response
        .map((json) => SupabaseFic.fromJson(json).toFic())
        .toList(growable: false);
  }

  Future<List<Shelf>> _fetchRemoteShelves(String userId) async {
    final response = await _supabase
        .from('shelves')
        .select()
        .eq('user_id', userId);
    return response
        .map((json) => SupabaseShelf.fromJson(json).toShelf())
        .toList(growable: false);
  }

  Future<List<FicShelf>> _fetchRemoteAssignments(String userId) async {
    final response = await _supabase
        .from('fic_shelves')
        .select()
        .eq('user_id', userId);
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
        .upsert(
          fics.map((fic) => SupabaseFic.fromFic(fic, userId).toJson()).toList(),
        );
  }

  Future<void> _pushLocalShelves(List<Shelf> shelves, String userId) async {
    if (shelves.isEmpty) {
      return;
    }

    await _supabase
        .from('shelves')
        .upsert(
          shelves
              .map((shelf) => SupabaseShelf.fromShelf(shelf, userId).toJson())
              .toList(),
        );
  }

  Future<void> _pushLocalAssignments(
    List<FicShelf> assignments,
    String userId,
  ) async {
    if (assignments.isEmpty) {
      return;
    }

    await _supabase
        .from('fic_shelves')
        .upsert(
          assignments
              .map(
                (assignment) =>
                    SupabaseFicShelf.fromFicShelf(assignment, userId).toJson(),
              )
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
    await _ficsDao.deleteAllFics();
    await _supabase
        .from('fics')
        .delete()
        .eq('user_id', _supabase.auth.currentUser!.id);
  }

  Future<void> permanentlyDeleteFic(String ficId) async {
    await _ficsDao.permanentlyDeleteFic(ficId);
    await _supabase.from('fics').delete().eq('id', ficId);
  }

  Future<void> permanentlyDeleteAllDeleted() async {
    await _ficsDao.permanentlyDeleteAllDeleted();
    await _supabase.from('fics').delete().eq('is_deleted', true);
  }

  Future<void> clearSyncState() async {
    await _setLastSyncAt(null);
    lastSyncAt.value = null;
  }

  Map<K, T> _mapBy<K, T>(Iterable<T> values, K Function(T value) keyOf) {
    return {for (final value in values) keyOf(value): value};
  }

  _SyncPlan<K, T> _reconcile<K, T>({
    required Map<K, T> localByKey,
    required Map<K, T> remoteByKey,
    required DateTime Function(T value) modifiedAt,
    required bool Function(T left, T right) areEqual,
  }) {
    final pushLocal = <T>[];
    final applyRemote = <T>[];
    final winners = <K, T>{};
    final keys = <K>{...localByKey.keys, ...remoteByKey.keys};

    for (final key in keys) {
      final local = localByKey[key];
      final remote = remoteByKey[key];

      if (local == null && remote != null) {
        winners[key] = remote;
        applyRemote.add(remote);
        continue;
      }

      if (remote == null && local != null) {
        winners[key] = local;
        pushLocal.add(local);
        continue;
      }

      if (local == null || remote == null) {
        continue;
      }

      if (modifiedAt(local).isAfter(modifiedAt(remote))) {
        winners[key] = local;
        if (!areEqual(local, remote)) {
          pushLocal.add(local);
        }
      } else {
        winners[key] = remote;
        if (!areEqual(local, remote)) {
          applyRemote.add(remote);
        }
      }
    }

    return _SyncPlan(
      pushLocal: pushLocal,
      applyRemote: applyRemote,
      winners: winners,
    );
  }

  Map<_FicShelfKey, FicShelf> _normalizeAssignments(
    Map<_FicShelfKey, FicShelf> assignments,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    return {
      for (final entry in assignments.entries)
        entry.key: _normalizeAssignment(entry.value, finalFics, finalShelves),
    };
  }

  FicShelf _normalizeAssignment(
    FicShelf assignment,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    if (assignment.isDeleted) {
      return assignment;
    }

    final fic = finalFics[assignment.ficId];
    final shelf = finalShelves[assignment.shelfId];
    final parentsActive =
        fic != null && !fic.isDeleted && shelf != null && !shelf.isDeleted;

    if (parentsActive) {
      return assignment;
    }

    final parentModifiedAt = [fic?.modifiedAt, shelf?.modifiedAt]
        .whereType<DateTime>()
        .fold<DateTime?>(null, (latest, value) {
          if (latest == null || value.isAfter(latest)) {
            return value;
          }
          return latest;
        });
    final tombstoneAt =
        parentModifiedAt != null &&
            parentModifiedAt.isAfter(assignment.modifiedAt)
        ? parentModifiedAt
        : assignment.modifiedAt;

    return assignment.copyWith(isDeleted: true, modifiedAt: tombstoneAt);
  }

  bool _parentsExist(
    FicShelf assignment,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    return finalFics.containsKey(assignment.ficId) &&
        finalShelves.containsKey(assignment.shelfId);
  }

  bool _ficsEqual(Fic left, Fic right) {
    return left.id == right.id &&
        left.title == right.title &&
        left.author == right.author &&
        left.words == right.words &&
        left.source == right.source &&
        left.description == right.description &&
        left.chapters == right.chapters &&
        left.status == right.status &&
        left.readStatus == right.readStatus &&
        left.readChapter == right.readChapter &&
        left.rating == right.rating &&
        left.review == right.review &&
        left.tags == right.tags &&
        _sameDateTime(left.createdAt, right.createdAt) &&
        _sameDateTime(left.updatedAt, right.updatedAt) &&
        _sameDateTime(left.addedAt, right.addedAt) &&
        _sameDateTime(left.finishedAt, right.finishedAt) &&
        _sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool _shelvesEqual(Shelf left, Shelf right) {
    return left.id == right.id &&
        left.name == right.name &&
        left.color == right.color &&
        left.description == right.description &&
        left.icon == right.icon &&
        _sameDateTime(left.createdAt, right.createdAt) &&
        _sameDateTime(left.updatedAt, right.updatedAt) &&
        _sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool _assignmentsEqual(FicShelf left, FicShelf right) {
    return left.ficId == right.ficId &&
        left.shelfId == right.shelfId &&
        _sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool _sameDateTime(DateTime? left, DateTime? right) {
    if (left == null || right == null) {
      return left == right;
    }

    return left.isAtSameMomentAs(right);
  }
}

class _SyncPlan<K, T> {
  final List<T> pushLocal;
  final List<T> applyRemote;
  final Map<K, T> winners;

  const _SyncPlan({
    required this.pushLocal,
    required this.applyRemote,
    required this.winners,
  });

  int get changeCount => pushLocal.length + applyRemote.length;
}

class _FicShelfKey {
  final String ficId;
  final String shelfId;

  const _FicShelfKey({required this.ficId, required this.shelfId});

  factory _FicShelfKey.fromAssignment(FicShelf assignment) {
    return _FicShelfKey(ficId: assignment.ficId, shelfId: assignment.shelfId);
  }

  @override
  bool operator ==(Object other) {
    return other is _FicShelfKey &&
        other.ficId == ficId &&
        other.shelfId == shelfId;
  }

  @override
  int get hashCode => Object.hash(ficId, shelfId);
}
