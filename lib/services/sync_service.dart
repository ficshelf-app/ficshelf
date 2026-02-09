import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/models/supabase_shelf.dart';
import 'package:ficshelf/models/supabase_fic_shelf.dart';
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

  SyncService(this._ficsDao, this._shelvesDao, this._supabase, this._errorReporter);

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
    final savedTime = await _getLastSyncAt();
    if (savedTime != null) {
      lastSyncAt.value = savedTime;
    }
  }

  Future<DateTime?> _getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTime = prefs.getString(_lastSyncAtKey);
    if (savedTime != null) {
      return DateTime.parse(savedTime);
    }
    return null;
  }

  Future<void> _setLastSyncAt(DateTime? time) async {
    final prefs = await SharedPreferences.getInstance();
    if (time == null) {
      await prefs.remove(_lastSyncAtKey);
      return;
    }

    await prefs.setString(_lastSyncAtKey, time.toIso8601String());
  }

  Future<int> sync(String userId) async {
    isSyncing.value = true;

    var syncedCount = 0;

    try {
      final lastSyncTime = await _getLastSyncAt();
      final DateTime now = DateTime.now().toUtc();

      // 1. Sync Fics
      final allLocalFics = await _ficsDao.select(_ficsDao.fics).get();
      final localFicsToSync = lastSyncTime == null
          ? allLocalFics
          : allLocalFics.where((fic) => fic.modifiedAt.isAfter(lastSyncTime)).toList();

      var remoteFicsQuery = _supabase.from('fics').select().eq('user_id', userId);
      if (lastSyncTime != null) {
        remoteFicsQuery = remoteFicsQuery.gt('modified_at', lastSyncTime.toIso8601String());
      }
      final remoteFicsData = await remoteFicsQuery;
      final remoteFics = remoteFicsData.map((data) => SupabaseFic.fromJson(data)).toList();

      if (localFicsToSync.isNotEmpty) {
        await _supabase
            .from('fics')
            .upsert(
              localFicsToSync.map((fic) => SupabaseFic.fromFic(fic, userId).toJson()).toList(),
            );
      }
      if (remoteFics.isNotEmpty) {
        await _ficsDao.batch((batch) {
          batch.insertAll(
            _ficsDao.fics,
            remoteFics.map((supabaseFic) => supabaseFic.toFic().toCompanion(true)),
            mode: .insertOrReplace,
          );
        });
      }

      // 2. Sync Shelves
      final allLocalShelves = await _shelvesDao.select(_shelvesDao.shelves).get();
      final localShelvesToSync = lastSyncTime == null
          ? allLocalShelves
          : allLocalShelves.where((s) => s.modifiedAt.isAfter(lastSyncTime)).toList();

      var remoteShelvesQuery = _supabase.from('shelves').select().eq('user_id', userId);
      if (lastSyncTime != null) {
        remoteShelvesQuery = remoteShelvesQuery.gt('modified_at', lastSyncTime.toIso8601String());
      }
      final remoteShelvesData = await remoteShelvesQuery;
      final remoteShelves = remoteShelvesData.map((data) => SupabaseShelf.fromJson(data)).toList();

      if (localShelvesToSync.isNotEmpty) {
        await _supabase
            .from('shelves')
            .upsert(
              localShelvesToSync.map((s) => SupabaseShelf.fromShelf(s, userId).toJson()).toList(),
            );
      }
      if (remoteShelves.isNotEmpty) {
        await _shelvesDao.batch((batch) {
          batch.insertAll(
            _shelvesDao.shelves,
            remoteShelves.map((s) => s.toShelf().toCompanion(true)),
            mode: .insertOrReplace,
          );
        });
      }

      // 3. Sync Fic Assignments (fic_shelves)
      final allLocalAssignments = await _shelvesDao.select(_shelvesDao.ficShelves).get();
      final localAssignmentsToSync = lastSyncTime == null
          ? allLocalAssignments
          : allLocalAssignments.where((a) => a.modifiedAt.isAfter(lastSyncTime)).toList();

      var remoteAssignmentsQuery = _supabase.from('fic_shelves').select().eq('user_id', userId);
      if (lastSyncTime != null) {
        remoteAssignmentsQuery = remoteAssignmentsQuery.gt(
          'modified_at',
          lastSyncTime.toIso8601String(),
        );
      }
      final remoteAssignmentsData = await remoteAssignmentsQuery;
      final remoteAssignments = remoteAssignmentsData
          .map((data) => SupabaseFicShelf.fromJson(data))
          .toList();

      if (localAssignmentsToSync.isNotEmpty) {
        await _supabase
            .from('fic_shelves')
            .upsert(
              localAssignmentsToSync
                  .map(
                    (a) => SupabaseFicShelf(
                      ficId: a.ficId,
                      shelfId: a.shelfId,
                      userId: userId,
                      modifiedAt: a.modifiedAt,
                    ).toJson(),
                  )
                  .toList(),
            );
      }
      if (remoteAssignments.isNotEmpty) {
        await _shelvesDao.batch((batch) {
          batch.insertAll(
            _shelvesDao.ficShelves,
            remoteAssignments.map(
              (a) => FicShelvesCompanion(
                ficId: Value(a.ficId),
                shelfId: Value(a.shelfId),
                modifiedAt: Value(a.modifiedAt),
              ),
            ),
            mode: .insertOrReplace,
          );
        });
      }

      syncedCount =
          localFicsToSync.length +
          remoteFics.length +
          localShelvesToSync.length +
          remoteShelves.length +
          localAssignmentsToSync.length +
          remoteAssignments.length;

      await _setLastSyncAt(now);
      lastSyncAt.value = now;
    } catch (e, stackTrace) {
      _errorReporter.log(e, stackTrace);
    } finally {
      isSyncing.value = false;
    }

    return syncedCount;
  }

  Future<void> deleteAllFics() async {
    await _ficsDao.deleteAllFics();
    await _supabase.from('fics').delete().eq('user_id', _supabase.auth.currentUser!.id);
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
}
