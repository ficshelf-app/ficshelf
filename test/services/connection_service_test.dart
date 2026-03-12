import 'dart:async';

import 'package:ficshelf/models/app_user.dart';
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
}

class FakeConnectivityAdapter implements ConnectivityAdapter {
  FakeConnectivityAdapter(this.currentStatus);

  final StreamController<InternetStatus> controller = StreamController<InternetStatus>.broadcast();
  InternetStatus currentStatus;

  @override
  Stream<InternetStatus> get onStatusChange => controller.stream;

  @override
  Future<InternetStatus> getCurrentStatus() async => currentStatus;

  Future<void> emit(InternetStatus status) async {
    currentStatus = status;
    controller.add(status);
    await Future<void>.delayed(.zero);
  }

  Future<void> dispose() async {
    await controller.close();
  }
}

void main() {
  late FakeAutoSyncService autoSyncService;
  late FakeUserService userService;
  late FakeConnectivityAdapter connectivity;
  late ConnectionService service;

  setUp(() {
    autoSyncService = FakeAutoSyncService();
    userService = FakeUserService();
    connectivity = FakeConnectivityAdapter(.disconnected);
    service = ConnectionService(autoSyncService, userService, connectivityAdapter: connectivity);
  });

  tearDown(() async {
    service.dispose();
    userService.currentUser.dispose();
    await connectivity.dispose();
  });

  group('ConnectionService connectivity coordination', () {
    test('initializes from current adapter status', () async {
      connectivity.currentStatus = .connected;

      await service.initialize();

      expect(service.isConnected.value, true);
    });

    test('starts and stops autosync for online users on connectivity changes', () async {
      userService.currentUser.value = createTestAppUser(type: .online);
      await service.initialize();

      await connectivity.emit(.connected);
      expect(autoSyncService.startCalls, 1);

      await connectivity.emit(.disconnected);
      expect(autoSyncService.stopCalls, 1);
    });

    test('ignores connectivity changes for offline users and after dispose', () async {
      userService.currentUser.value = createTestAppUser(type: .offline);
      await service.initialize();

      await connectivity.emit(.connected);
      expect(autoSyncService.startCalls, 0);

      service.dispose();
      await connectivity.emit(.disconnected);
      expect(autoSyncService.stopCalls, 0);
    });
  });
}
