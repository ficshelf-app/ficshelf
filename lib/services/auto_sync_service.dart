import 'dart:async';
import 'package:drift/drift.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_service.dart';
import 'package:signals_hooks/signals_hooks.dart';

// Auto-sync state signal
final isAutoSyncRunning = signal(false);

// Hook to access the auto-sync signal (returns the signal itself for reactive updates)
FlutterSignal<bool> useIsAutoSyncRunning() => useExistingSignal(isAutoSyncRunning);

class AutoSyncService {
  static final AutoSyncService _instance = ._internal();
  factory AutoSyncService() => _instance;
  AutoSyncService._internal();

  static final db = useDb();
  static final SyncService _syncService = useSyncService();

  Timer? _syncTimer;
  StreamSubscription<Set<TableUpdate>>? _updateListener;

  Future<void> start() async {
    if (isAutoSyncRunning.value) return;
    isAutoSyncRunning.value = true;

    await _performSync();

    _updateListener = db.tableUpdates(.onTable(db.fics)).listen((event) {
      _performSync();
    });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSync();
    });
  }

  void stop() {
    _updateListener?.cancel();
    _syncTimer?.cancel();
    _updateListener = null;
    _syncTimer = null;
    isAutoSyncRunning.value = false;
  }

  Future<void> _performSync() async {
    final user = currentUser.value;

    if (user?.isOnline != true) {
      return;
    }

    try {
      await _syncService.sync(user!.id);
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
    }
  }

  void dispose() {
    stop();
  }
}
