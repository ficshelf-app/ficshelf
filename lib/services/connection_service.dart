import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class ConnectionService {
  static final ConnectionService _instance = ._internal();
  factory ConnectionService() => _instance;
  ConnectionService._internal();

  final ValueNotifier<bool> connected = ValueNotifier(false);
  StreamSubscription? _subscription;

  void initialize() {
    _subscription =
        InternetConnection.createInstance(
          checkInterval: const Duration(seconds: 15),
          useDefaultOptions: false,
          customCheckOptions: [InternetCheckOption(uri: Uri.parse('https://one.one.one.one'))],
        ).onStatusChange.listen((InternetStatus status) {
          connected.value = status == .connected;
        });
  }

  void dispose() {
    _subscription?.cancel();
  }
}
