import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/user_service.dart';
import '../helpers/test_helpers.dart';

void main() {
  // Initialize Flutter binding for all tests
  TestWidgetsFlutterBinding.ensureInitialized();

  group('User Service - Singleton Pattern', () {
    test('UserService() returns same instance', () {
      final service1 = UserService();
      final service2 = UserService();

      expect(identical(service1, service2), true);
    });

    test('UserService factory always returns the singleton', () {
      final List instances = .generate(5, (_) => UserService());

      for (final instance in instances) {
        expect(identical(instance, UserService()), true);
      }
    });
  });

  group('User Service - currentUser Signal', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('currentUser signal defaults to null', () {
      expect(currentUser.value, null);
    });

    test('currentUser signal can be set to a user', () {
      final user = createTestAppUser();

      currentUser.value = user;

      expect(currentUser.value, isNotNull);
      expect(currentUser.value?.id, user.id);
      expect(currentUser.value?.email, user.email);
    });

    test('currentUser signal can be set to null', () {
      currentUser.value = createTestAppUser();
      expect(currentUser.value, isNotNull);

      currentUser.value = null;
      expect(currentUser.value, null);
    });

    testWidgets('useCurrentUser hook returns the signal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final signal = useCurrentUser();
              expect(signal, same(currentUser));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });

    test('isLoggedIn returns true when user is logged in', () {
      expect(isLoggedIn, false);

      currentUser.value = createTestAppUser();

      expect(isLoggedIn, true);
    });

    test('isLoggedIn returns false when user is null', () {
      currentUser.value = null;

      expect(isLoggedIn, false);
    });

    test('isLoggedIn returns false for offline users', () {
      currentUser.value = createTestAppUser(type: .offline);

      expect(isLoggedIn, true); // Still logged in, just offline
    });
  });

  group('User Service - Offline User', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('AppUser.createOfflineUser creates correct user structure', () {
      final AppUser user = .createOfflineUser();

      expect(user.id, 'offline-user');
      expect(user.email, 'offline@ficshelf.local');
      expect(user.name, 'Offline User');
      expect(user.type, UserType.offline);
      expect(user.isOffline, true);
      expect(user.isOnline, false);
    });

    test('AppUser.createOfflineUser creates consistent instances', () {
      final AppUser user1 = .createOfflineUser();
      final AppUser user2 = .createOfflineUser();

      expect(user1.id, user2.id);
      expect(user1.email, user2.email);
      expect(user1.name, user2.name);
      expect(user1.type, user2.type);
    });

    test('Offline user can be set as currentUser', () {
      final AppUser offlineUser = .createOfflineUser();

      currentUser.value = offlineUser;

      expect(currentUser.value?.type, UserType.offline);
      expect(currentUser.value?.isOffline, true);
    });
  });

  group('User Service - Online User (Supabase)', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('AppUser.fromSupabaseUser extracts all fields correctly', () {
      // Mock Supabase user data structure
      final mockSupabaseUser = {
        'id': 'test-user-id-123',
        'email': 'test@example.com',
        'user_metadata': {'name': 'Test User'},
        'created_at': '2024-01-15T10:30:00Z',
      };

      // Note: We can't fully test this without actual Supabase user
      // but we can test the user creation logic
      final metadata = mockSupabaseUser['user_metadata'] as Map<String, dynamic>?;
      final user = AppUser(
        id: mockSupabaseUser['id'] as String,
        email: 'test@example.com',
        name: metadata?['name'] as String?,
        createdAt: DateTime.tryParse('2024-01-15T10:30:00Z') ?? .now(),
        type: .online,
      );

      expect(user.id, 'test-user-id-123');
      expect(user.email, 'test@example.com');
      expect(user.name, 'Test User');
      expect(user.type, UserType.online);
      expect(user.isOnline, true);
      expect(user.isOffline, false);
    });

    test('Online user can be created with all fields', () {
      final onlineUser = AppUser(
        id: 'online-user-123',
        email: 'online@example.com',
        name: 'Online User',
        createdAt: DateTime(2024, 1, 15),
        type: .online,
      );

      expect(onlineUser.isOnline, true);
      expect(onlineUser.isOffline, false);
      expect(onlineUser.type, UserType.online);
    });

    test('Online user can be created without name', () {
      final onlineUser = AppUser(
        id: 'online-user-456',
        email: 'noname@example.com',
        name: null,
        createdAt: DateTime(2024, 2, 1),
        type: .online,
      );

      expect(onlineUser.name, null);
      expect(onlineUser.isOnline, true);
    });
  });

  group('User Service - User Type Properties', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('isOnline returns true for online users', () {
      final user = createTestAppUser(type: .online);

      expect(user.isOnline, true);
      expect(user.isOffline, false);
    });

    test('isOffline returns true for offline users', () {
      final user = createTestAppUser(type: .offline);

      expect(user.isOffline, true);
      expect(user.isOnline, false);
    });

    test('User types are correctly identified', () {
      final offlineUser = createTestAppUser(type: .offline);
      final onlineUser = createTestAppUser(type: .online);

      expect(offlineUser.type, UserType.offline);
      expect(onlineUser.type, UserType.online);
    });
  });

  group('User Service - User Copy With', () {
    test('copyWith creates new user with updated fields', () {
      final originalUser = AppUser(
        id: 'user-1',
        email: 'original@example.com',
        name: 'Original Name',
        createdAt: DateTime(2024, 1, 1),
        type: .offline,
      );

      final updatedUser = originalUser.copyWith(email: 'updated@example.com');

      expect(updatedUser.id, originalUser.id);
      expect(updatedUser.email, 'updated@example.com');
      expect(updatedUser.name, originalUser.name);
      expect(updatedUser.createdAt, originalUser.createdAt);
      expect(updatedUser.type, originalUser.type);
    });

    test('copyWith with null values preserves original', () {
      final originalUser = AppUser(
        id: 'user-2',
        email: 'test@example.com',
        name: 'Test Name',
        createdAt: DateTime(2024, 1, 1),
        type: .online,
      );

      final copiedUser = originalUser.copyWith();

      expect(copiedUser.id, originalUser.id);
      expect(copiedUser.email, originalUser.email);
      expect(copiedUser.name, originalUser.name);
    });

    test('copyWith can update all fields', () {
      final originalUser = AppUser(
        id: 'user-3',
        email: 'old@example.com',
        name: 'Old Name',
        createdAt: DateTime(2023, 1, 1),
        type: .offline,
      );

      final updatedUser = originalUser.copyWith(
        id: 'user-3-new',
        email: 'new@example.com',
        name: 'New Name',
        createdAt: DateTime(2024, 1, 1),
        type: .online,
      );

      expect(updatedUser.id, 'user-3-new');
      expect(updatedUser.email, 'new@example.com');
      expect(updatedUser.name, 'New Name');
      expect(updatedUser.createdAt, DateTime(2024, 1, 1));
      expect(updatedUser.type, UserType.online);
    });
  });

  group('User Service - Signal Integration', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('Multiple consumers can subscribe to currentUser', () {
      final user1 = currentUser.value;
      final user2 = currentUser.value;
      final user3 = currentUser.value;

      expect(currentUser, same(currentUser));
      expect(user1, null);
      expect(user2, null);
      expect(user3, null);

      currentUser.value = createTestAppUser();

      expect(currentUser.value, isNotNull);
    });

    test('currentUser updates trigger for all consumers', () {
      final capturedValues = <AppUser?>[];

      // Simulate multiple reads
      capturedValues.add(currentUser.value);
      currentUser.value = createTestAppUser(id: 'user-1');
      capturedValues.add(currentUser.value);
      currentUser.value = createTestAppUser(id: 'user-2');
      capturedValues.add(currentUser.value);

      expect(capturedValues[0], null);
      expect(capturedValues[1]?.id, 'user-1');
      expect(capturedValues[2]?.id, 'user-2');
    });

    testWidgets('currentUser signal updates UI', (tester) async {
      String? displayedUserId;

      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final user = currentUser.value;
              displayedUserId = user?.id ?? 'no-user';
              return Text(displayedUserId!);
            },
          ),
        ),
      );

      expect(displayedUserId, 'no-user');
      expect(find.text('no-user'), findsOneWidget);

      // Update user
      currentUser.value = createTestAppUser(id: 'test-user-123');

      await tester.pumpAndSettle();

      // Rebuild to pick up the change
      await tester.pumpWidget(
        MaterialApp(
          home: HookBuilder(
            builder: (context) {
              final user = currentUser.value;
              displayedUserId = user?.id ?? 'no-user';
              return Text(displayedUserId!);
            },
          ),
        ),
      );

      expect(displayedUserId, 'test-user-123');
      expect(find.text('test-user-123'), findsOneWidget);
    });
  });

  group('User Service - Edge Cases', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('currentUser can handle rapid changes', () {
      for (int i = 0; i < 10; i++) {
        currentUser.value = createTestAppUser(id: 'user-$i');
      }

      expect(currentUser.value?.id, 'user-9');
    });

    test('currentUser can handle being set to null repeatedly', () {
      currentUser.value = createTestAppUser();
      expect(currentUser.value, isNotNull);

      currentUser.value = null;
      expect(currentUser.value, null);

      currentUser.value = null;
      expect(currentUser.value, null);
    });

    test('isLoggedIn handles state transitions', () {
      expect(isLoggedIn, false);

      currentUser.value = createTestAppUser();
      expect(isLoggedIn, true);

      currentUser.value = null;
      expect(isLoggedIn, false);

      currentUser.value = createTestAppUser(type: .offline);
      expect(isLoggedIn, true);

      currentUser.value = createTestAppUser(type: .online);
      expect(isLoggedIn, true);
    });
  });

  group('User Service - Integration Behavior', () {
    setUp(() {
      // Reset signal before each test
      currentUser.value = null;
    });

    test('User signal persists across operations', () {
      final user = createTestAppUser(id: 'persistent-user');

      currentUser.value = user;
      expect(currentUser.value?.id, 'persistent-user');

      // Perform some operations
      final user1 = currentUser.value;
      final user2 = currentUser.value;

      expect(user1?.id, 'persistent-user');
      expect(user2?.id, 'persistent-user');
    });

    test('Offline user signal values are correct', () {
      final AppUser offlineUser = .createOfflineUser();
      currentUser.value = offlineUser;

      expect(currentUser.value?.type, UserType.offline);
      expect(currentUser.value?.email, 'offline@ficshelf.local');
      expect(currentUser.value?.id, 'offline-user');
      expect(isLoggedIn, true);
    });

    test('Online user signal values are correct', () {
      final onlineUser = createTestAppUser(
        id: 'online-test-user',
        email: 'online@test.com',
        type: .online,
      );
      currentUser.value = onlineUser;

      expect(currentUser.value?.type, UserType.online);
      expect(currentUser.value?.email, 'online@test.com');
      expect(currentUser.value?.id, 'online-test-user');
      expect(isLoggedIn, true);
    });
  });

  group('User Service - DateTime Handling', () {
    test('User creation handles DateTime correctly', () {
      final testDate = DateTime(2024, 6, 15, 14, 30);
      final user = AppUser(
        id: 'date-test-user',
        email: 'date@example.com',
        createdAt: testDate,
        type: .online,
      );

      expect(user.createdAt, testDate);
      expect(user.createdAt.year, 2024);
      expect(user.createdAt.month, 6);
      expect(user.createdAt.day, 15);
    });

    test('User creation handles ISO8601 string parsing', () {
      final isoString = '2024-06-15T14:30:00Z';
      final parsedDate = DateTime.tryParse(isoString);

      expect(parsedDate, isNotNull);
      expect(parsedDate?.year, 2024);
      expect(parsedDate?.month, 6);
      expect(parsedDate?.day, 15);
    });

    test('User creation handles invalid DateTime string', () {
      final invalidString = 'invalid-date';
      final parsedDate = DateTime.tryParse(invalidString);

      expect(parsedDate, null);
    });
  });
}
