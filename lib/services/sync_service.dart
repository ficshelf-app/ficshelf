import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@singleton
class SyncService {
  final FicsDao _ficsDao;
  final SupabaseClient _supabase;
  final ErrorReporter _errorReporter;

  final isSyncing = ValueNotifier(false);
  final lastSyncAt = ValueNotifier<DateTime?>(null);

  static const String _lastSyncAtKey = 'last_sync_at';

  SyncService(this._ficsDao, this._supabase, this._errorReporter);

  @factoryMethod
  static Future<SyncService> create(
    FicsDao ficsDao,
    SupabaseClient supabase,
    ErrorReporter errorReporter,
  ) async {
    final instance = SyncService(ficsDao, supabase, errorReporter);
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

      final allLocalFics = await _ficsDao.select(_ficsDao.fics).get();

      final localFicsToSync = lastSyncTime == null
          ? allLocalFics
          : allLocalFics.where((fic) => fic.modifiedAt.isAfter(lastSyncTime)).toList();

      var remoteQuery = _supabase.from('fics').select().eq('user_id', userId);

      if (lastSyncTime != null) {
        remoteQuery = remoteQuery.gt('modified_at', lastSyncTime.toIso8601String());
      }

      final remoteData = await remoteQuery;
      final remoteFics = remoteData.map((data) => SupabaseFic.fromJson(data)).toList();

      syncedCount = localFicsToSync
          .map((fic) => fic.id)
          .toSet()
          .union(remoteFics.map((fic) => fic.id).toSet())
          .length;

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
