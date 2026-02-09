import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

@singleton
class AutoSyncService {
  final FicsDao _db;
  final ShelvesDao _shelvesDao;
  final UserService _userService;
  final SyncService _syncService;
  final ShelfService _shelfService;
  final ErrorReporter _errorReporter;

  AutoSyncService(
    this._db,
    this._shelvesDao,
    this._userService,
    this._syncService,
    this._shelfService,
    this._errorReporter,
  ) {
    _userService.currentUser.addListener(_onUserOnlineStatusChanged);
  }

  Timer? _syncTimer;
  StreamSubscription<Set<TableUpdate>>? _updateListener;
  StreamSubscription<Set<TableUpdate>>? _shelfUpdateListener;

  final isRunning = ValueNotifier(false);

  void _onUserOnlineStatusChanged() {
    if (_userService.currentUser.value?.isOnline == true) {
      start();
    } else {
      stop();
    }
  }

  Future<void> start() async {
    if (isRunning.value) return;
    isRunning.value = true;

    await _performSync();
    await _shelfService.ensureDefaultShelves();

    _updateListener = _db.tableUpdates(TableUpdateQuery.onTable(_db.fics)).listen((event) {
      _performSync();
    });

    _shelfUpdateListener = _db
        .tableUpdates(TableUpdateQuery.onTable(_shelvesDao.shelves))
        .listen((event) {
          _performSync();
        });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSync();
    });
  }

  void stop() {
    _updateListener?.cancel();
    _shelfUpdateListener?.cancel();
    _syncTimer?.cancel();
    _updateListener = null;
    _shelfUpdateListener = null;
    _syncTimer = null;
    isRunning.value = false;
  }


  Future<void> _performSync() async {
    try {
      if (_userService.currentUser.value?.isOnline == true) {
        await _syncService.sync(_userService.currentUser.value!.id);
      }
    } catch (e, stackTrace) {
      _errorReporter.log(e, stackTrace);
    }
  }

  void dispose() {
    stop();
    _userService.currentUser.removeListener(_onUserOnlineStatusChanged);
  }
}
