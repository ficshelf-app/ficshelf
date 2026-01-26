import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/utils/error_service.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signals_hooks/signals_hooks.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Sync state signals
final isSyncing = signal(false);
final lastSyncAt = signal<DateTime?>(null);

// Hooks to access the sync signals (returns the signals themselves for reactive updates)
FlutterSignal<bool> useIsSyncing() => useExistingSignal(isSyncing);
FlutterSignal<DateTime?> useLastSyncAt() => useExistingSignal(lastSyncAt);

class SyncService {
  final FicsDao _ficsDao;
  final SupabaseClient _supabase;

  static const String _lastSyncAtKey = 'last_sync_at';

  SyncService({required FicsDao ficsDao, required SupabaseClient supabase})
    : _ficsDao = ficsDao,
      _supabase = supabase {
    _init();
  }

  Future<void> _init() async {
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

  Future<void> _setLastSyncAt(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncAtKey, time.toIso8601String());
  }

  Future<int> sync() async {
    isSyncing.value = true;

    var syncedCount = 0;

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final lastSyncTime = await _getLastSyncAt();
      final DateTime now = .now();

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

        triggerRefresh();
      }

      await _setLastSyncAt(now);
      lastSyncAt.value = now;
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
    } finally {
      isSyncing.value = false;
    }

    return syncedCount;
  }

  Future<void> permanentlyDeleteFic(String ficId) async {
    await _ficsDao.deleteFic(ficId);
    await _supabase.from('fics').delete().eq('id', ficId);
    triggerRefresh();
  }

  Future<void> permanentlyDeleteAllDeleted() async {
    await _ficsDao.permanentlyDeleteAllDeleted();
    await _supabase.from('fics').delete().eq('is_deleted', true);
    triggerRefresh();
  }

  Future<void> clearSyncState() async {
    await _setLastSyncAt(.fromMillisecondsSinceEpoch(0));
    lastSyncAt.value = null;
    triggerRefresh();
  }
}

// Shared refresh trigger
final _refreshDebouncer = Debouncer();
final refreshTrigger = signal(0);

FlutterSignal<int> useRefreshTrigger() => useExistingSignal(refreshTrigger);
void triggerRefresh() => _refreshDebouncer.debounce(
  duration: const Duration(milliseconds: 500),
  onDebounce: () => refreshTrigger.value++,
);
