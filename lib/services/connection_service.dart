import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

@Environment(appEnvironment)
@singleton
class ConnectionService {
  new(this._autoSyncService, this._userService, [InternetConnection? connection])
    : _connection =
          connection ??
          InternetConnection.createInstance(
            checkInterval: const Duration(seconds: 15),
            useDefaultOptions: false,
            customCheckOptions: [
              if (MyPlatform.isWeb)
                InternetCheckOption(uri: .parse('https://one.one.one.one'))
              else if (MyPlatform.isAndroid)
                InternetCheckOption(
                  uri: .parse('http://connectivitycheck.gstatic.com/generate_204'),
                  responseStatusFn: (response) => response.statusCode == 204,
                )
              else if (MyPlatform.isIOS)
                InternetCheckOption(uri: .parse('http://www.apple.com/library/test/success.html')),
            ],
          );
  StreamSubscription<InternetStatus>? _subscription;
  final AutoSyncService _autoSyncService;
  final UserService _userService;
  final InternetConnection _connection;
  final ValueNotifier<bool> isConnected = ValueNotifier(false);

  @factoryMethod
  static Future<ConnectionService> create(
    AutoSyncService autoSyncService,
    UserService userService,
  ) async {
    final service = ConnectionService(autoSyncService, userService);
    await service.initialize();
    return service;
  }

  Future<void> initialize() async {
    _subscription = _connection.onStatusChange.listen((status) {
      isConnected.value = status == .connected;
      _evaluateAutoSync();
    });

    isConnected.value = await _connection.internetStatus == .connected;
    _evaluateAutoSync();
    _userService.currentUser.addListener(_onUserChanged);
  }

  void _onUserChanged() {
    _evaluateAutoSync();
  }

  /// Single owner of the "auto-sync runs while an online user is active and
  /// the device is connected" policy.
  void _evaluateAutoSync() {
    if (isConnected.value && _userService.onlineUserId != null) {
      unawaited(_autoSyncService.start());
    } else {
      _autoSyncService.stop();
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _userService.currentUser.removeListener(_onUserChanged);
  }
}
