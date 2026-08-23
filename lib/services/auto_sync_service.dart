import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

@singleton
class AutoSyncService {
  final FicsDao _db;
  final ShelvesDao _shelvesDao;
  final UserService _userService;
  final SyncService _syncService;
  final ErrorReporter _errorReporter;
  static const _syncDebounce = Duration(milliseconds: 350);

  AutoSyncService(
    this._db,
    this._shelvesDao,
    this._userService,
    this._syncService,
    this._errorReporter,
  ) {
    _userService.currentUser.addListener(_onUserOnlineStatusChanged);
  }

  Timer? _syncTimer;
  Timer? _debounceTimer;
  StreamSubscription<Set<TableUpdate>>? _updateListener;
  StreamSubscription<Set<TableUpdate>>? _shelfUpdateListener;
  StreamSubscription<Set<TableUpdate>>? _assignmentUpdateListener;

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

    _updateListener = _db.tableUpdates(TableUpdateQuery.onTable(_db.fics)).listen((event) {
      _scheduleSync();
    });

    _shelfUpdateListener = _db.tableUpdates(TableUpdateQuery.onTable(_shelvesDao.shelves)).listen((
      event,
    ) {
      _scheduleSync();
    });

    _assignmentUpdateListener = _db
        .tableUpdates(TableUpdateQuery.onTable(_shelvesDao.ficShelves))
        .listen((event) {
          _scheduleSync();
        });

    _syncTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _performSync();
    });
  }

  void stop() {
    _updateListener?.cancel();
    _shelfUpdateListener?.cancel();
    _assignmentUpdateListener?.cancel();
    _syncTimer?.cancel();
    _debounceTimer?.cancel();
    _updateListener = null;
    _shelfUpdateListener = null;
    _assignmentUpdateListener = null;
    _syncTimer = null;
    _debounceTimer = null;
    isRunning.value = false;
  }

  void _scheduleSync() {
    if (!isRunning.value || _syncService.isApplyingRemoteChanges) {
      return;
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(_syncDebounce, _performSync);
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
