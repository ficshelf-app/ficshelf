import 'dart:async';
import 'package:drift/drift.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/connection_hook.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_service.dart';
import 'package:flutter/foundation.dart';

class AutoSyncService {
  static final AutoSyncService _instance = ._internal();
  factory AutoSyncService() => _instance;
  AutoSyncService._internal();

  static final db = useDb();
  static final SyncService _syncService = useSyncService();
  static final _userService = UserService();

  Timer? _syncTimer;
  ValueNotifier<bool> isRunning = ValueNotifier(false);
  StreamSubscription<Set<TableUpdate>>? _updateListener;

  void _connectionListener() {
    if (!connected.value) {
      stop();
    } else {
      start();
    }
  }

  Future<void> start() async {
    if (isRunning.value || !connected.value) return;
    isRunning.value = true;

    await _performSyncAndTriggerRefresh();

    _updateListener = db.tableUpdates(.onTable(db.fics)).listen((event) {
      _performSyncAndTriggerRefresh();
    });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSyncAndTriggerRefresh();
    });

    connected.addListener(_connectionListener);
  }

  void stop() {
    _updateListener?.cancel();
    _syncTimer?.cancel();
    _updateListener = null;
    _syncTimer = null;
    isRunning.value = false;
  }

  Future<void> _performSyncAndTriggerRefresh() async {
    final user = _userService.currentUser.value;
    if (user?.isOnline != true) {
      return;
    }

    try {
      await _syncService.sync();
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
    }
  }

  void dispose() {
    connected.removeListener(_connectionListener);
    stop();
  }
}
