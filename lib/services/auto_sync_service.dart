import 'dart:async';
import 'package:drift/drift.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

@singleton
class AutoSyncService {
  final FicsDao _db;
  final SyncService _syncService;
  final UserService _userService;
  final ErrorReporter _errorReporter;

  AutoSyncService(this._db, this._syncService, this._userService, this._errorReporter);

  Timer? _syncTimer;
  StreamSubscription<Set<TableUpdate>>? _updateListener;

  final isRunning = ValueNotifier(false);

  Future<void> start() async {
    if (isRunning.value) return;
    isRunning.value = true;

    await _performSync();

    _updateListener = _db.tableUpdates(.onTable(_db.fics)).listen((event) {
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
    isRunning.value = false;
  }

  Future<void> _performSync() async {
    final user = _userService.currentUser.value;

    if (user?.isOnline != true) {
      return;
    }

    try {
      await _syncService.sync(user!.id);
    } catch (e, stackTrace) {
      _errorReporter.log(e, stackTrace);
    }
  }

  void dispose() {
    stop();
  }
}
