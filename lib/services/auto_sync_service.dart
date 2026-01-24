import 'dart:async';
import 'package:drift/drift.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/connection_hook.dart';
import 'package:ficshelf/hooks/state_hooks.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/utils/error_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AutoSyncService {
  static final AutoSyncService _instance = ._internal();
  factory AutoSyncService() => _instance;
  AutoSyncService._internal();

  static final db = useDb();
  static final SyncService _syncService = useSyncService();

  Timer? _syncTimer;
  bool _isRunning = false;
  StreamSubscription<Set<TableUpdate>>? _updateListener;

  void _startConnectionListener() {
    connected.addListener(() {
      if (!connected.value) {
        connected.removeListener(_startConnectionListener);
        stop();
      }
    });
  }

  void _stopConnectionListener() {
    connected.addListener(() {
      if (connected.value) {
        connected.removeListener(_stopConnectionListener);
        start();
      }
    });
  }

  void start() async {
    if (_isRunning || !connected.value) return;
    _isRunning = true;

    _performSyncAndTriggerRefresh();

    _updateListener = db.tableUpdates().listen((event) {
      _performSyncAndTriggerRefresh();
    });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSyncAndTriggerRefresh();
    });

    connected.addListener(_startConnectionListener);
  }

  void stop() {
    _updateListener?.cancel();
    _syncTimer?.cancel();
    _updateListener = null;
    _syncTimer = null;

    connected.addListener(_stopConnectionListener);

    _isRunning = false;
  }

  Future<void> _performSyncAndTriggerRefresh() async {
    final auth = Supabase.instance.client.auth;
    if (auth.currentUser == null) {
      return;
    }

    try {
      await _syncService.sync();
      refreshTrigger.value++;
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
    }
  }

  void restart() {
    stop();
    start();
  }

  void dispose() {
    stop();
  }
}
