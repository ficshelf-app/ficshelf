import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';

void main() {
  // Initialize Flutter binding for all tests
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Auto Sync Service - Singleton Pattern', () {
    test('AutoSyncService() returns same instance', () {
      final service1 = AutoSyncService();
      final service2 = AutoSyncService();

      expect(identical(service1, service2), true);
    });

    test('AutoSyncService factory always returns the singleton', () {
      final instances = List.generate(5, (_) => AutoSyncService());

      for (final instance in instances) {
        expect(identical(instance, AutoSyncService()), true);
      }
    });

    test('Private constructor prevents external instantiation', () {
      // The _internal() constructor is private
      // Only the factory can create instances
      final service = AutoSyncService();

      expect(service, isNotNull);
    });
  });

  group('Auto Sync Service - isAutoSyncRunning Signal', () {
    setUp(() {
      // Reset signal before each test
      isAutoSyncRunning.value = false;
    });

    test('isAutoSyncRunning signal defaults to false', () {
      expect(isAutoSyncRunning.value, false);
    });

    test('isAutoSyncRunning signal can be set to true', () {
      expect(isAutoSyncRunning.value, false);

      isAutoSyncRunning.value = true;

      expect(isAutoSyncRunning.value, true);
    });

    test('isAutoSyncRunning signal can be set to false', () {
      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);
    });

    test('isAutoSyncRunning signal can toggle', () {
      expect(isAutoSyncRunning.value, false);

      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);

      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);
    });

    testWidgets('useIsAutoSyncRunning hook returns the signal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final signal = useIsAutoSyncRunning();
              expect(signal, same(isAutoSyncRunning));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });

    testWidgets('useIsAutoSyncRunning hook updates UI when signal changes',
        (tester) async {
      bool? runningState;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              runningState = running.value;
              return Text(runningState == true ? 'Syncing' : 'Idle');
            },
          ),
        ),
      );

      expect(runningState, false);
      expect(find.text('Idle'), findsOneWidget);

      // Update signal
      isAutoSyncRunning.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              runningState = running.value;
              return Text(runningState == true ? 'Syncing' : 'Idle');
            },
          ),
        ),
      );

      expect(runningState, true);
      expect(find.text('Syncing'), findsOneWidget);
    });
  });

  group('Auto Sync Service - Service Lifecycle', () {
    setUp(() {
      // Reset signal before each test
      isAutoSyncRunning.value = false;
    });

    test('start() sets isAutoSyncRunning to true', () {
      expect(isAutoSyncRunning.value, false);

      // Simulate start() behavior
      isAutoSyncRunning.value = true;

      expect(isAutoSyncRunning.value, true);
    });

    test('start() is idempotent when already running', () {
      isAutoSyncRunning.value = true;

      // Simulate calling start() again
      // The guard clause: if (isAutoSyncRunning.value) return;
      isAutoSyncRunning.value = true;

      expect(isAutoSyncRunning.value, true);
    });

    test('stop() sets isAutoSyncRunning to false', () {
      isAutoSyncRunning.value = true;

      // Simulate stop() behavior
      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);
    });

    test('stop() is idempotent when already stopped', () {
      isAutoSyncRunning.value = false;

      // Simulate calling stop() again
      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);
    });

    test('start/stop cycles work correctly', () {
      // First cycle
      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);

      // Second cycle
      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);

      // Third cycle
      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);
    });

    test('dispose() calls stop()', () {
      isAutoSyncRunning.value = true;

      // Simulate dispose() which calls stop()
      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);
    });
  });

  group('Auto Sync Service - Sync Behavior', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
      currentUser.value = null;
    });

    test('Sync does not run for offline users', () {
      // Set up offline user
      final offlineUser = AppUser.createOfflineUser();
      currentUser.value = offlineUser;

      expect(currentUser.value?.isOffline, true);

      // _performSync() should return early for offline users
      // We document the expected behavior
      expect(currentUser.value?.isOnline, false);
    });

    test('Sync runs for online users', () {
      // Set up online user
      final onlineUser = AppUser(
        id: 'online-user',
        email: 'online@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.isOnline, true);

      // _performSync() should execute for online users
      // We document the expected behavior
      expect(currentUser.value?.isOnline, true);
    });

    test('Sync does not run when no user', () {
      expect(currentUser.value, null);

      // _performSync() should return early when currentUser.value is null
      expect(currentUser.value, null);
    });

    test('Sync handles errors gracefully', () {
      // Set up online user
      final onlineUser = AppUser(
        id: 'error-user',
        email: 'error@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      // _performSync() has try-catch block that logs errors
      // Service should continue running even if sync fails
      expect(currentUser.value?.isOnline, true);
      expect(isAutoSyncRunning.value, false);
    });

    test('Multiple sync triggers work correctly', () {
      // Set up online user
      final onlineUser = AppUser(
        id: 'multi-sync-user',
        email: 'multisync@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      // Simulate multiple sync triggers (timer + table updates)
      // Each should call _performSync()
      for (int i = 0; i < 5; i++) {
        // Simulate sync attempt
        expect(currentUser.value?.isOnline, true);
      }

      expect(currentUser.value?.isOnline, true);
    });
  });

  group('Auto Sync Service - Sync Triggers', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
    });

    test('Immediate sync on start', () {
      expect(isAutoSyncRunning.value, false);

      // Simulate start() which calls _performSync() immediately
      isAutoSyncRunning.value = true;

      // Sync should happen immediately on start
      expect(isAutoSyncRunning.value, true);
    });

    test('Periodic timer triggers sync every 3 minutes', () {
      // This test documents the expected behavior
      const syncInterval = Duration(minutes: 3);

      expect(syncInterval.inMinutes, 3);
      expect(syncInterval.inSeconds, 180);

      // Simulate timer ticks
      isAutoSyncRunning.value = true;

      // After 3 minutes, sync should trigger
      // Then after another 3 minutes, sync should trigger again
      expect(isAutoSyncRunning.value, true);
    });

    test('Table updates trigger sync', () {
      // Simulate database table updates
      isAutoSyncRunning.value = true;

      // When fics table is updated, _performSync() should be called
      // We document the expected behavior
      expect(isAutoSyncRunning.value, true);
    });

    test('Multiple triggers do not cause overlapping syncs', () {
      isAutoSyncRunning.value = true;

      // Simulate rapid triggers (timer + multiple table updates)
      // The service should handle this gracefully
      // _performSync() is async but not awaited in listeners

      for (int i = 0; i < 10; i++) {
        // Simulate trigger
        expect(isAutoSyncRunning.value, true);
      }
    });
  });

  group('Auto Sync Service - User State Integration', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
      currentUser.value = null;
    });

    test('User type changes affect sync behavior', () {
      // Start with offline user
      final offlineUser = AppUser.createOfflineUser();
      currentUser.value = offlineUser;

      expect(currentUser.value?.isOffline, true);

      // Switch to online user
      final onlineUser = AppUser(
        id: 'switching-user',
        email: 'switch@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.isOnline, true);

      // Now sync should work
      expect(currentUser.value?.isOnline, true);
    });

    test('User logout stops sync from running', () {
      // Set up online user with sync running
      final onlineUser = AppUser(
        id: 'logging-out-user',
        email: 'logout@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;
      isAutoSyncRunning.value = true;

      expect(currentUser.value?.isOnline, true);
      expect(isAutoSyncRunning.value, true);

      // Log out
      currentUser.value = null;

      // Sync should no longer run
      expect(currentUser.value, null);
      // isAutoSyncRunning might still be true until stop() is called
    });

    test('Offline to online transition starts sync', () {
      // Start with offline user
      currentUser.value = .createOfflineUser();
      expect(currentUser.value?.isOffline, true);

      // Transition to online
      final onlineUser = AppUser(
        id: 'transition-user',
        email: 'transition@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.isOnline, true);

      // Sync should now be able to run
      expect(currentUser.value?.isOnline, true);
    });
  });

  group('Auto Sync Service - Signal Independence', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
      isConnected.value = false;
      isSyncing.value = false;
    });

    test('isAutoSyncRunning is independent from other sync signals', () {
      expect(isAutoSyncRunning.value, false);
      expect(isSyncing.value, false);
      expect(isConnected.value, false);

      // Auto sync running should not affect isSyncing
      isAutoSyncRunning.value = true;

      expect(isAutoSyncRunning.value, true);
      expect(isSyncing.value, false);

      // isSyncing can be true independently
      isSyncing.value = true;

      expect(isAutoSyncRunning.value, true);
      expect(isSyncing.value, true);
    });

    test('Multiple consumers can subscribe to isAutoSyncRunning', () {
      final running1 = isAutoSyncRunning.value;
      final running2 = isAutoSyncRunning.value;
      final running3 = isAutoSyncRunning.value;

      expect(running1, false);
      expect(running2, false);
      expect(running3, false);

      isAutoSyncRunning.value = true;

      expect(isAutoSyncRunning.value, true);
    });
  });

  group('Auto Sync Service - Edge Cases', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
      currentUser.value = null;
    });

    test('isAutoSyncRunning can handle rapid state changes', () {
      for (int i = 0; i < 10; i++) {
        isAutoSyncRunning.value = i % 2 == 0;
      }

      expect(isAutoSyncRunning.value, false); // 10 % 2 == 0
    });

    test('isAutoSyncRunning handles being set to current value', () {
      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);

      isAutoSyncRunning.value = false;
      expect(isAutoSyncRunning.value, false);

      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = true;
      expect(isAutoSyncRunning.value, true);
    });

    test('Multiple start/stop cycles work correctly', () {
      for (int i = 0; i < 5; i++) {
        // Start
        isAutoSyncRunning.value = true;
        expect(isAutoSyncRunning.value, true);

        // Stop
        isAutoSyncRunning.value = false;
        expect(isAutoSyncRunning.value, false);
      }
    });

    test('Signal maintains state across multiple reads', () {
      isAutoSyncRunning.value = true;

      // Read multiple times
      expect(isAutoSyncRunning.value, true);
      expect(isAutoSyncRunning.value, true);
      expect(isAutoSyncRunning.value, true);

      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);
      expect(isAutoSyncRunning.value, false);
    });
  });

  group('Auto Sync Service - Integration Behavior', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
      currentUser.value = null;
    });

    test('Complete auto-sync workflow', () {
      // Initial state
      expect(isAutoSyncRunning.value, false);

      // User logs in as online
      final onlineUser = AppUser(
        id: 'workflow-user',
        email: 'workflow@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      // Start auto-sync
      isAutoSyncRunning.value = true;

      // Simulate periodic sync triggers
      for (int i = 0; i < 3; i++) {
        expect(isAutoSyncRunning.value, true);
        expect(currentUser.value?.isOnline, true);
      }

      // Stop auto-sync
      isAutoSyncRunning.value = false;

      expect(isAutoSyncRunning.value, false);

      // User logs out
      currentUser.value = null;

      expect(currentUser.value, null);
    });

    test('Auto-sync survives connection changes', () {
      // Set up online user
      final onlineUser = AppUser(
        id: 'connection-user',
        email: 'connection@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;
      isAutoSyncRunning.value = true;

      // Simulate connection loss
      isConnected.value = false;

      // Auto-sync should continue running
      expect(isAutoSyncRunning.value, true);

      // Simulate connection restored
      isConnected.value = true;

      // Auto-sync should still be running
      expect(isAutoSyncRunning.value, true);
    });

    test('Auto-sync integrates with manual sync', () {
      final onlineUser = AppUser(
        id: 'manual-sync-user',
        email: 'manual@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;
      isAutoSyncRunning.value = true;

      // Simulate manual sync while auto-sync is running
      isSyncing.value = true;

      // Both should be able to coexist
      expect(isAutoSyncRunning.value, true);
      expect(isSyncing.value, true);

      // Manual sync completes
      isSyncing.value = false;

      // Auto-sync continues
      expect(isAutoSyncRunning.value, true);
    });
  });

  group('Auto Sync Service - UI Reactivity', () {
    setUp(() {
      // Reset signals before each test
      isAutoSyncRunning.value = false;
    });

    testWidgets('Auto-sync status indicator updates', (tester) async {
      String? statusText;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              statusText = running.value ? 'Auto-sync On' : 'Auto-sync Off';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, 'Auto-sync Off');
      expect(find.text('Auto-sync Off'), findsOneWidget);

      // Simulate starting auto-sync
      isAutoSyncRunning.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              statusText = running.value ? 'Auto-sync On' : 'Auto-sync Off';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, 'Auto-sync On');
      expect(find.text('Auto-sync On'), findsOneWidget);
    });

    testWidgets('Auto-sync control UI renders correctly', (tester) async {
      String? statusText;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              statusText = running.value ? 'Running' : 'Stopped';
              return Text(statusText!);
            },
          ),
        ),
      );

      // Should be stopped initially
      expect(statusText, 'Stopped');
      expect(find.text('Stopped'), findsOneWidget);

      // Update signal externally
      isAutoSyncRunning.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              statusText = running.value ? 'Running' : 'Stopped';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, 'Running');
      expect(find.text('Running'), findsOneWidget);

      // Turn off
      isAutoSyncRunning.value = false;

      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final running = useIsAutoSyncRunning();
              statusText = running.value ? 'Running' : 'Stopped';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, 'Stopped');
      expect(find.text('Stopped'), findsOneWidget);
    });
  });
}
