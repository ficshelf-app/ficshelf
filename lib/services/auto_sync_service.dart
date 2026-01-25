import 'dart:async';
import 'package:drift/drift.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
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

  Future<void> start() async {
    debugPrint('AutoSyncService: start');

    if (isRunning.value) return;
    isRunning.value = true;

    await _performSync();

    _updateListener = db.tableUpdates(.onTable(db.fics)).listen((event) {
      _performSync();
    });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSync();
    });
  }

  void stop() {
    debugPrint('AutoSyncService: stop');
    
    _updateListener?.cancel();
    _syncTimer?.cancel();
    _updateListener = null;
    _syncTimer = null;
    isRunning.value = false;
  }

  Future<void> _performSync() async {
    final user = _userService.currentUser.value;
    debugPrint('AutoSyncService: ${user?.isOnline}');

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
    stop();
  }
}
