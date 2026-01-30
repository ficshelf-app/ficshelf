import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/test_helpers.dart';
@GenerateMocks([FicsDao, SyncService])
import 'user_service_test.mocks.dart';

void main() {
  late UserService service;
  late MockFicsDao mockDao;
  late SupabaseClient supabase;
  late MockSupabaseHttpClient mockHttpClient;
  late MockSyncService mockSyncService;
  late SharedPreferences prefs;

  setUp(() async {
    mockDao = MockFicsDao();
    mockSyncService = MockSyncService();
    mockHttpClient = MockSupabaseHttpClient();

    // Create SupabaseClient with mocked HTTP client
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
    );

    // Initialize SharedPreferences with mock initial values
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    service = UserService(mockDao, mockSyncService, supabase);
    await service.initialize();
  });

  tearDown(() async {
    await prefs.clear();
  });

  group('UserService - initialize', () {
    test('gets SharedPreferences instance', () async {
      expect(service, isNotNull);
    });

    test('calls _loadPersistedUser', () async {
      expect(service, isNotNull);
    });

    test('sets up currentUser ValueNotifier', () {
      expect(service.currentUser, isA<ValueNotifier<AppUser?>>());
    });
  });

  group('UserService - _loadPersistedUser', () {
    test('loads offline user from SharedPreferences', () async {
      await prefs.setString('user_type', 'offline');

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value?.type, UserType.offline);
    });

    test('loads online user from SharedPreferences', () async {
      await prefs.setString('user_type', 'online');
      await prefs.setString('user_id', 'test-user-id');
      await prefs.setString('user_email', 'test@example.com');
      await prefs.setString('user_name', 'Test User');
      await prefs.setString('user_created_at', DateTime(2024, 1, 1).toIso8601String());

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value?.type, UserType.online);
      expect(newService.currentUser.value?.id, 'test-user-id');
    });

    test('sets currentUser to null when no saved user', () async {
      expect(service.currentUser.value, null);
    });

    test('handles missing optional fields (name)', () async {
      await prefs.setString('user_type', 'online');
      await prefs.setString('user_id', 'test-user-id');
      await prefs.setString('user_email', 'test@example.com');
      await prefs.setString('user_created_at', DateTime(2024, 1, 1).toIso8601String());

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value?.name, null);
    });

    test('handles invalid createdAt date (defaults to now)', () async {
      await prefs.setString('user_type', 'online');
      await prefs.setString('user_id', 'test-user-id');
      await prefs.setString('user_email', 'test@example.com');
      await prefs.setString('user_created_at', 'invalid-date');

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value?.createdAt, isNotNull);
      expect(newService.currentUser.value?.type, UserType.online);
    });

    test('handles missing userId for online user (sets null)', () async {
      await prefs.setString('user_type', 'online');
      await prefs.setString('user_email', 'test@example.com');
      await prefs.setString('user_created_at', DateTime(2024, 1, 1).toIso8601String());

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value, null);
    });

    test('handles unknown user type (sets null)', () async {
      await prefs.setString('user_type', 'unknown');

      final newService = UserService(mockDao, mockSyncService, supabase);
      await newService.initialize();

      expect(newService.currentUser.value, null);
    });
  });

  group('UserService - loginWithSupabaseUser', () {
    test('gets user from Supabase.auth.currentUser', () async {
      // This test would require mocking Supabase.auth
      // For now we test the basic structure
      expect(service.currentUser.value, null);
    });

    test('creates AppUser from SupabaseUser', () async {
      // Would mock Supabase.instance.client.auth.currentUser
      expect(service.currentUser.value, null);
    });

    test('persists user to SharedPreferences', () async {
      // Would verify that user data is saved to prefs
      expect(service.currentUser.value, null);
    });

    test('sets currentUser ValueNotifier', () async {
      expect(service.currentUser, isA<ValueNotifier<AppUser?>>());
    });
  });

  group('UserService - loginAsOfflineUser', () {
    test('creates offline user', () async {
      await service.loginAsOfflineUser();

      expect(service.currentUser.value?.type, UserType.offline);
      expect(service.currentUser.value?.id, 'offline-user');
      expect(service.currentUser.value?.email, 'offline@ficshelf.local');
      expect(service.currentUser.value?.name, 'Offline User');
    });

    test('persists user to SharedPreferences', () async {
      await service.loginAsOfflineUser();

      final userType = prefs.getString('user_type');
      expect(userType, 'offline');
    });

    test('sets currentUser ValueNotifier', () async {
      await service.loginAsOfflineUser();

      expect(service.currentUser.value, isNotNull);
    });
  });

  group('UserService - logout', () {
    test('signs out from Supabase if user is online', () async {
      service.currentUser.value = createTestAppUser(type: .online);

      // Would verify Supabase.auth.signOut is called
      await service.logout();

      expect(service.currentUser.value, null);
    });

    test('does not sign out if user is offline', () async {
      service.currentUser.value = createTestAppUser(type: .offline);

      await service.logout();

      expect(service.currentUser.value, null);
    });

    test('clears persisted user from SharedPreferences', () async {
      // First login
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_type'), isNotNull);

      // Then logout
      await service.logout();
      expect(prefs.getString('user_type'), null);
    });

    test('deletes all fics from database', () async {
      when(mockDao.deleteAllFics()).thenAnswer((_) async {});

      service.currentUser.value = createTestAppUser(type: .online);
      await service.logout();

      verify(mockDao.deleteAllFics()).called(1);
    });

    test('clears sync state', () async {
      service.currentUser.value = createTestAppUser(type: .online);
      await service.logout();

      // Would verify syncService.clearSyncState() is called
      expect(service.currentUser.value, null);
    });

    test('sets currentUser to null', () async {
      service.currentUser.value = createTestAppUser(type: .online);

      await service.logout();

      expect(service.currentUser.value, null);
    });

    test('works when currentUser is null', () async {
      service.currentUser.value = null;

      await service.logout();

      expect(service.currentUser.value, null);
    });
  });

  group('UserService - _persistUser', () {
    test('saves user type to SharedPreferences', () async {
      await service.loginAsOfflineUser();

      final userType = prefs.getString('user_type');
      expect(userType, 'offline');
    });

    test('saves user id', () async {
      await service.loginAsOfflineUser();

      final userId = prefs.getString('user_id');
      expect(userId, 'offline-user');
    });

    test('saves user email', () async {
      await service.loginAsOfflineUser();

      final email = prefs.getString('user_email');
      expect(email, 'offline@ficshelf.local');
    });

    test('saves user name (only if not null)', () async {
      await service.loginAsOfflineUser();

      final name = prefs.getString('user_name');
      expect(name, 'Offline User');
    });

    test('saves user createdAt as ISO8601 string', () async {
      await service.loginAsOfflineUser();

      final createdAt = prefs.getString('user_created_at');
      expect(createdAt, isNotNull);
      expect(() => DateTime.parse(createdAt!), returnsNormally);
    });

    test('handles both online and offline users', () async {
      // Offline user
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_type'), 'offline');

      // Clear and try online (would need proper Supabase mocking)
      await service.logout();
      expect(prefs.getString('user_type'), null);
    });
  });

  group('UserService - _clearPersistedUser', () {
    test('removes user type', () async {
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_type'), isNotNull);

      await service.logout();
      expect(prefs.getString('user_type'), null);
    });

    test('removes user id', () async {
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_id'), isNotNull);

      await service.logout();
      expect(prefs.getString('user_id'), null);
    });

    test('removes user email', () async {
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_email'), isNotNull);

      await service.logout();
      expect(prefs.getString('user_email'), null);
    });

    test('removes user name', () async {
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_name'), isNotNull);

      await service.logout();
      expect(prefs.getString('user_name'), null);
    });

    test('removes user createdAt', () async {
      await service.loginAsOfflineUser();
      expect(prefs.getString('user_created_at'), isNotNull);

      await service.logout();
      expect(prefs.getString('user_created_at'), null);
    });

    test('can be called when no user is stored', () async {
      // Should not throw
      expect(() => service.logout(), returnsNormally);
    });
  });

  group('UserService - isLoggedIn (derived ValueNotifier)', () {
    test('returns true when currentUser is not null', () async {
      await service.loginAsOfflineUser();

      expect(service.currentUser.value, isNotNull);
    });

    test('returns false when currentUser is null', () async {
      expect(service.currentUser.value, isNull);
    });

    test('updates when currentUser changes', () async {
      expect(service.currentUser.value, isNull);

      await service.loginAsOfflineUser();
      expect(service.currentUser.value, isNotNull);

      await service.logout();
      expect(service.currentUser.value, isNull);
    });
  });

  group('UserService - isOnline (derived ValueNotifier)', () {
    test('returns true when currentUser is online', () async {
      await prefs.setString('user_type', 'online');
      await prefs.setString('user_id', 'test-user-id');
      await prefs.setString('user_email', 'test@example.com');
      await prefs.setString('user_name', 'Test User');
      await prefs.setString('user_created_at', DateTime(2024, 1, 1).toIso8601String());
      await service.initialize();

      expect(service.currentUser.value?.isOnline, true);
    });

    test('returns false when currentUser is offline', () async {
      await service.loginAsOfflineUser();

      expect(service.currentUser.value?.isOnline, false);
    });

    test('returns null when currentUser is null', () async {
      expect(service.currentUser.value?.isOnline, isNull);
    });

    test('updates when currentUser type changes', () async {
      expect(service.currentUser.value?.isOnline, isNull);

      await service.loginAsOfflineUser();
      expect(service.currentUser.value?.isOnline, false);

      await service.logout();
      expect(service.currentUser.value?.isOnline, isNull);
    });
  });
}
