import 'dart:async';
import 'dart:io';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:injectable/injectable.dart';

@singleton
class ConnectionService {
  StreamSubscription? _subscription;
  final AutoSyncService _autoSyncService;
  final UserService _userService;
  final isConnected = ValueNotifier(false);

  ConnectionService(this._autoSyncService, this._userService);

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
    _subscription =
        InternetConnection.createInstance(
          checkInterval: const Duration(seconds: 15),
          useDefaultOptions: false,
          customCheckOptions: [
            if (kIsWeb)
              InternetCheckOption(uri: .parse('https://one.one.one.one'))
            else if (Platform.isAndroid)
              InternetCheckOption(
                uri: .parse('http://connectivitycheck.gstatic.com/generate_204'),
                responseStatusFn: (response) => response.statusCode == 204,
              )
            else if (Platform.isIOS)
              InternetCheckOption(uri: .parse('http://www.apple.com/library/test/success.html')),
          ],
        ).onStatusChange.listen((InternetStatus status) {
          isConnected.value = status == .connected;

          if (_userService.currentUser.value?.isOnline == true) {
            if (isConnected.value) {
              _autoSyncService.start();
            } else {
              _autoSyncService.stop();
            }
          }
        });

    isConnected.value = await InternetConnection().internetStatus == .connected;
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
