import 'dart:async';

import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mockito/mockito.dart';

import '../support/test_harness.dart';

class FakeAutoSyncService extends Mock implements AutoSyncService {
  int startCalls = 0;
  int stopCalls = 0;

  @override
  Future<void> start() async {
    startCalls++;
  }

  @override
  void stop() {
    stopCalls++;
  }
}

class FakeUserService extends Mock implements UserService {
  @override
  final ValueNotifier<AppUser?> currentUser = ValueNotifier<AppUser?>(null);

  @override
  String? get onlineUserId => currentUser.value?.onlineId;
}

/// A controllable [InternetConnection] for testing.
class TestInternetConnection extends InternetConnection {
  final StreamController<InternetStatus> _controller = StreamController<InternetStatus>.broadcast();
  InternetStatus _currentStatus = .disconnected;

  TestInternetConnection()
    : super.createInstance(
        customCheckOptions: [InternetCheckOption(uri: Uri.parse('http://127.0.0.1:1'))],
      );

  void emit(InternetStatus status) {
    _currentStatus = status;
    _controller.add(status);
  }

  @override
  Stream<InternetStatus> get onStatusChange => _controller.stream;

  @override
  Future<InternetStatus> get internetStatus async => _currentStatus;
}

void main() {
  late FakeAutoSyncService autoSyncService;
  late FakeUserService userService;
  late TestInternetConnection connection;
  late ConnectionService service;

  setUp(() {
    autoSyncService = FakeAutoSyncService();
    userService = FakeUserService();
    connection = TestInternetConnection();
    service = ConnectionService(autoSyncService, userService, connection);
  });

  tearDown(() async {
    service.dispose();
    userService.currentUser.dispose();
  });

  group('ConnectionService connectivity coordination', () {
    test('initializes from current connection status', () async {
      connection.emit(.connected);

      await service.initialize();

      expect(service.isConnected.value, true);
    });

    test('starts and stops autosync for online users on connectivity changes', () async {
      userService.currentUser.value = createTestAppUser(type: .online);
      await service.initialize();

      connection.emit(.connected);
      await Future<void>.delayed(.zero);
      await Future<void>.delayed(.zero);
      expect(autoSyncService.startCalls, 1);

      connection.emit(.disconnected);
      await Future<void>.delayed(.zero);
      // one stop at init (disconnected at boot) + one on the disconnect event
      expect(autoSyncService.stopCalls, 2);
    });

    test('starts auto-sync at boot when an online user is already active and connected', () async {
      userService.currentUser.value = createTestAppUser(type: .online);
      connection.emit(.connected);

      await service.initialize();
      await Future<void>.delayed(.zero);

      expect(service.isConnected.value, true);
      expect(autoSyncService.startCalls, 1);
    });

    test('ignores connectivity changes for offline users and after dispose', () async {
      userService.currentUser.value = createTestAppUser(type: .offline);
      await service.initialize();

      connection.emit(.connected);
      await Future<void>.delayed(.zero);
      expect(autoSyncService.startCalls, 0);

      final stopsBeforeDispose = autoSyncService.stopCalls;
      service.dispose();
      connection.emit(.disconnected);
      await Future<void>.delayed(.zero);
      expect(autoSyncService.stopCalls, stopsBeforeDispose);
    });
  });
}
