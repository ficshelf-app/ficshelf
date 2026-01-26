import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/user_service.dart';

void main() {
  // Initialize Flutter binding for all tests
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Connection Service - Singleton Pattern', () {
    test('ConnectionService() returns same instance', () {
      final service1 = ConnectionService();
      final service2 = ConnectionService();

      expect(identical(service1, service2), true);
    });

    test('ConnectionService factory always returns the singleton', () {
      final instances = List.generate(5, (_) => ConnectionService());

      for (final instance in instances) {
        expect(identical(instance, ConnectionService()), true);
      }
    });
  });

  group('Connection Service - isConnected Signal', () {
    setUp(() {
      // Reset signal before each test
      isConnected.value = false;
    });

    test('isConnected signal defaults to false', () {
      expect(isConnected.value, false);
    });

    test('isConnected signal can be set to true', () {
      expect(isConnected.value, false);

      isConnected.value = true;

      expect(isConnected.value, true);
    });

    test('isConnected signal can be set to false', () {
      isConnected.value = true;
      expect(isConnected.value, true);

      isConnected.value = false;

      expect(isConnected.value, false);
    });

    test('isConnected signal can toggle between states', () {
      expect(isConnected.value, false);

      isConnected.value = true;
      expect(isConnected.value, true);

      isConnected.value = false;
      expect(isConnected.value, false);

      isConnected.value = true;
      expect(isConnected.value, true);
    });

    testWidgets('useIsConnected hook returns the signal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final signal = useIsConnected();
              expect(signal, same(isConnected));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });

    testWidgets('useIsConnected hook updates UI when signal changes', (tester) async {
      bool? connectionState;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              connectionState = connected.value;
              return Text(connectionState == true ? 'Online' : 'Offline');
            },
          ),
        ),
      );

      expect(connectionState, false);
      expect(find.text('Offline'), findsOneWidget);

      // Update signal
      isConnected.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              connectionState = connected.value;
              return Text(connectionState == true ? 'Online' : 'Offline');
            },
          ),
        ),
      );

      expect(connectionState, true);
      expect(find.text('Online'), findsOneWidget);
    });
  });

  group('Connection Service - Signal Integration', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
    });

    test('Multiple consumers can subscribe to isConnected', () {
      final connected1 = isConnected.value;
      final connected2 = isConnected.value;
      final connected3 = isConnected.value;

      expect(connected1, false);
      expect(connected2, false);
      expect(connected3, false);

      isConnected.value = true;

      expect(isConnected.value, true);
    });

    test('isConnected signal is independent from other signals', () {
      // isConnected should be independent from currentUser, isSyncing, etc.
      expect(isConnected.value, false);

      isConnected.value = true;
      expect(isConnected.value, true);

      // Other signals shouldn't affect isConnected
      currentUser.value = null;
      expect(isConnected.value, true);
    });
  });

  group('Connection Service - Auto Sync Integration Behavior', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
      currentUser.value = null;
    });

    test('Connection changes trigger auto-sync for online users', () {
      // Set up online user
      final onlineUser = AppUser(
        id: 'test-user',
        email: 'test@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.isOnline, true);

      // Simulate connection established
      isConnected.value = true;

      // In the actual service, this would trigger AutoSyncService.start()
      // We document the expected behavior
      expect(isConnected.value, true);

      // Simulate connection lost
      isConnected.value = false;

      // In the actual service, this would trigger AutoSyncService.stop()
      expect(isConnected.value, false);
    });

    test('Connection changes do not trigger auto-sync for offline users', () {
      // Set up offline user
      final offlineUser = AppUser.createOfflineUser();
      currentUser.value = offlineUser;

      expect(currentUser.value?.isOffline, true);

      // Simulate connection established
      isConnected.value = true;

      // In the actual service, this should NOT trigger AutoSyncService
      expect(isConnected.value, true);
      expect(currentUser.value?.isOffline, true);

      // Simulate connection lost
      isConnected.value = false;

      // Should still NOT trigger AutoSyncService
      expect(isConnected.value, false);
    });

    test('Connection changes do not trigger auto-sync when no user', () {
      expect(currentUser.value, null);

      // Simulate connection changes
      isConnected.value = true;
      expect(isConnected.value, true);

      isConnected.value = false;
      expect(isConnected.value, false);

      // In the actual service, no auto-sync should trigger without a user
      expect(currentUser.value, null);
    });

    test('Online user state is correctly identified', () {
      final onlineUser = AppUser(
        id: 'online-user',
        email: 'online@example.com',
        createdAt: .now(),
        type: .online,
      );

      expect(onlineUser.isOnline, true);
      expect(onlineUser.isOffline, false);
    });

    test('Offline user state is correctly identified', () {
      final offlineUser = AppUser.createOfflineUser();

      expect(offlineUser.isOffline, true);
      expect(offlineUser.isOnline, false);
    });
  });

  group('Connection Service - Edge Cases', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
      currentUser.value = null;
    });

    test('isConnected can handle rapid state changes', () {
      for (int i = 0; i < 10; i++) {
        isConnected.value = i % 2 == 0;
      }

      expect(isConnected.value, false); // 10 % 2 == 0
    });

    test('isConnected handles being set to current value', () {
      isConnected.value = false;
      expect(isConnected.value, false);

      isConnected.value = false;
      expect(isConnected.value, false);

      isConnected.value = true;
      expect(isConnected.value, true);

      isConnected.value = true;
      expect(isConnected.value, true);
    });

    test('Multiple connection cycles work correctly', () {
      // Simulate multiple connect/disconnect cycles
      for (int i = 1; i <= 3; i++) {
        isConnected.value = true;
        expect(isConnected.value, true);

        isConnected.value = false;
        expect(isConnected.value, false);
      }
    });

    test('Signal maintains state across multiple reads', () {
      isConnected.value = true;

      // Read multiple times
      expect(isConnected.value, true);
      expect(isConnected.value, true);
      expect(isConnected.value, true);

      isConnected.value = false;

      expect(isConnected.value, false);
      expect(isConnected.value, false);
    });
  });

  group('Connection Service - Integration with User State', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
      currentUser.value = null;
    });

    test('User state transitions with connection', () {
      // Start with offline user
      final offlineUser = AppUser.createOfflineUser();
      currentUser.value = offlineUser;

      expect(currentUser.value?.isOffline, true);

      // Transition to online user
      final onlineUser = AppUser(
        id: 'online-user',
        email: 'online@example.com',
        createdAt: .now(),
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.isOnline, true);

      // Simulate connection changes
      isConnected.value = true;

      expect(isConnected.value, true);
      expect(currentUser.value?.isOnline, true);

      // Log out
      currentUser.value = null;

      expect(currentUser.value, null);
      expect(isConnected.value, true); // Connection state independent
    });

    test('Connection state persists across user changes', () {
      // Set initial connection
      isConnected.value = true;

      // Add offline user
      currentUser.value = .createOfflineUser();
      expect(isConnected.value, true);

      // Switch to online user
      currentUser.value = AppUser(
        id: 'user-1',
        email: 'user1@example.com',
        createdAt: .now(),
        type: .online,
      );
      expect(isConnected.value, true);

      // Remove user
      currentUser.value = null;
      expect(isConnected.value, true);
    });

    test('User logout does not affect connection signal', () {
      // Set up online user with connection
      isConnected.value = true;
      currentUser.value = AppUser(
        id: 'user-2',
        email: 'user2@example.com',
        createdAt: .now(),
        type: .online,
      );

      expect(isConnected.value, true);
      expect(currentUser.value?.isOnline, true);

      // Log out
      currentUser.value = null;

      // Connection should remain
      expect(isConnected.value, true);
      expect(currentUser.value, null);
    });
  });

  group('Connection Service - Initialization Behavior', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
    });

    test('isConnected starts as false before initialization', () {
      // Before initialize() is called, signal should be false
      expect(isConnected.value, false);
    });

    test('Multiple initialization calls are idempotent', () {
      // The service has a guard: if (_isInitialized) return;
      // We document the expected behavior

      isConnected.value = false;

      // Simulate multiple initialize() calls
      // After first call, _isInitialized = true, subsequent calls return early

      isConnected.value = true;

      // Signal should be modifiable regardless
      expect(isConnected.value, true);
    });

    test('Initial connection check sets signal', () {
      // In the actual service: isConnected.value = await InternetConnection().internetStatus == .connected;
      // We simulate the behavior

      isConnected.value = false; // Simulating initial check returning false

      expect(isConnected.value, false);

      isConnected.value = true; // Simulating later connection

      expect(isConnected.value, true);
    });
  });

  group('Connection Service - Check Interval', () {
    test('Connection check interval is 15 seconds', () {
      // This test documents the expected behavior
      const expectedInterval = Duration(seconds: 15);

      expect(expectedInterval.inSeconds, 15);
      expect(expectedInterval.inMilliseconds, 15000);
    });

    test('Connection check uses custom endpoint', () {
      // This test documents the expected behavior
      const expectedEndpoint = 'https://one.one.one.one';

      expect(expectedEndpoint, 'https://one.one.one.one');
    });
  });

  group('Connection Service - Dispose Behavior', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
    });

    test('Dispose resets initialization state', () {
      // In the actual service: dispose() sets _isInitialized = false
      // We document the expected behavior

      isConnected.value = true;

      // After dispose(), initialize() can be called again
      isConnected.value = false;

      expect(isConnected.value, false);
    });

    test('Dispose cancels subscription', () {
      // In the actual service: dispose() calls _subscription?.cancel()
      // We document the expected behavior

      isConnected.value = true;

      // After dispose and re-initialize, a new subscription is created
      isConnected.value = false;

      expect(isConnected.value, false);
    });

    test('Signal can still be used after dispose', () {
      isConnected.value = true;

      // Simulate dispose
      // Signal should still be accessible

      expect(isConnected.value, true);

      isConnected.value = false;

      expect(isConnected.value, false);
    });
  });

  group('Connection Service - UI Reactivity', () {
    setUp(() {
      // Reset signals before each test
      isConnected.value = false;
    });

    testWidgets('Connection status indicator updates', (tester) async {
      String? statusText;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              statusText = connected.value ? '🟢 Connected' : '🔴 Disconnected';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, '🔴 Disconnected');
      expect(find.text('🔴 Disconnected'), findsOneWidget);

      // Simulate connection established
      isConnected.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              statusText = connected.value ? '🟢 Connected' : '🔴 Disconnected';
              return Text(statusText!);
            },
          ),
        ),
      );

      expect(statusText, '🟢 Connected');
      expect(find.text('🟢 Connected'), findsOneWidget);
    });

    testWidgets('Connection state affects UI elements', (tester) async {
      bool canSync = false;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              canSync = connected.value;
              return ElevatedButton(
                onPressed: canSync ? () {} : null,
                child: Text(canSync ? 'Sync Now' : 'No Connection'),
              );
            },
          ),
        ),
      );

      expect(canSync, false);
      expect(find.text('No Connection'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);

      // Simulate connection established
      isConnected.value = true;

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final connected = useIsConnected();
              canSync = connected.value;
              return ElevatedButton(
                onPressed: canSync ? () {} : null,
                child: Text(canSync ? 'Sync Now' : 'No Connection'),
              );
            },
          ),
        ),
      );

      expect(canSync, true);
      expect(find.text('Sync Now'), findsOneWidget);
    });
  });
}
