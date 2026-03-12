import 'dart:async';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:injectable/injectable.dart';

abstract class ConnectivityAdapter {
  Stream<InternetStatus> get onStatusChange;
  Future<InternetStatus> getCurrentStatus();
}

class InternetConnectivityAdapter implements ConnectivityAdapter {
  InternetConnectivityAdapter()
    : _subscriptionConnection = InternetConnection.createInstance(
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

  final InternetConnection _subscriptionConnection;

  @override
  Stream<InternetStatus> get onStatusChange => _subscriptionConnection.onStatusChange;

  @override
  Future<InternetStatus> getCurrentStatus() async {
    return InternetConnection().internetStatus;
  }
}

@singleton
class ConnectionService {
  StreamSubscription? _subscription;
  final AutoSyncService _autoSyncService;
  final UserService _userService;
  final ConnectivityAdapter _connectivityAdapter;
  final isConnected = ValueNotifier(false);

  ConnectionService(
    this._autoSyncService,
    this._userService, {
    ConnectivityAdapter? connectivityAdapter,
  }) : _connectivityAdapter = connectivityAdapter ?? InternetConnectivityAdapter();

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
    _subscription = _connectivityAdapter.onStatusChange.listen((InternetStatus status) {
      isConnected.value = status == .connected;

      if (_userService.currentUser.value?.isOnline == true) {
        if (isConnected.value) {
          _autoSyncService.start();
        } else {
          _autoSyncService.stop();
        }
      }
    });

    isConnected.value = await _connectivityAdapter.getCurrentStatus() == .connected;
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
