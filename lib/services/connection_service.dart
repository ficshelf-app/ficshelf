import 'dart:async';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:signals_hooks/signals_hooks.dart';

// Connection state signal
final isConnected = signal(false);

// Hook to access the connection signal (returns the signal itself for reactive updates)
FlutterSignal<bool> useIsConnected() => useExistingSignal(isConnected);

class ConnectionService {
  ConnectionService._();

  static final ConnectionService _instance = ._();

  factory ConnectionService() => _instance;

  static final AutoSyncService _autoSyncService = AutoSyncService();
  StreamSubscription? _subscription;
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    _subscription =
        InternetConnection.createInstance(
          checkInterval: const Duration(seconds: 15),
          useDefaultOptions: false,
          customCheckOptions: [InternetCheckOption(uri: .parse('https://one.one.one.one'))],
        ).onStatusChange.listen((InternetStatus status) {
          isConnected.value = status == .connected;

          // Only start/stop auto-sync for online users
          if (currentUser.value?.isOnline == true) {
            if (isConnected.value) {
              _autoSyncService.start();
            } else {
              _autoSyncService.stop();
            }
          }
        });

    isConnected.value = await InternetConnection().internetStatus == .connected;

    _isInitialized = true;
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _isInitialized = false;
  }
}
