import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class ConnectionService {
  ConnectionService._();

  static final ConnectionService _instance = ._();

  factory ConnectionService() => _instance;

  final ValueNotifier<bool> connected = ValueNotifier(false);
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
          connected.value = status == .connected;
        });

    connected.value = await InternetConnection().internetStatus == .connected;
    
    _isInitialized = true;
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _isInitialized = false;
  }
}
