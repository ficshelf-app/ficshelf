import 'dart:convert';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

class RecordingSyncService extends Mock implements SyncService {
  int clearSyncStateCalls = 0;
  int abortCalls = 0;

  @override
  Future<void> clearSyncState() async {
    clearSyncStateCalls++;
  }

  @override
  void abortInFlightSync() {
    abortCalls++;
  }
}

void main() {
  late Database db;
  late RecordingSyncService syncService;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = createInMemoryDatabase();
    syncService = RecordingSyncService();
    mockHttpClient = MockSupabaseHttpClient();
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedSupabaseUser() async {
    final user = User(
      id: 'supabase-user',
      appMetadata: const {},
      userMetadata: const {'name': 'Supa User'},
      aud: 'authenticated',
      email: 'user@example.com',
      createdAt: DateTime(2024, 1, 1).toIso8601String(),
    );

    await supabase.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token',
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'user': user.toJson(),
      }),
    );
  }

  group('UserService persistence and auth flows', () {
    test('loads persisted offline and online users', () async {
      SharedPreferences.setMockInitialValues({'user_type': 'offline'});
      final offlineService = UserService(db.ficsDao, syncService, supabase);
      await offlineService.initialize();
      expect(offlineService.currentUser.value?.isOffline, true);

      SharedPreferences.setMockInitialValues({
        'user_type': 'online',
        'user_id': 'online-user',
        'user_email': 'online@example.com',
        'user_name': 'Online User',
        'user_created_at': DateTime(2024, 2, 2).toIso8601String(),
      });
      final onlineService = UserService(db.ficsDao, syncService, supabase);
      await onlineService.initialize();

      expect(onlineService.currentUser.value?.isOnline, true);
      expect(onlineService.currentUser.value?.id, 'online-user');
      expect(onlineService.currentUser.value?.name, 'Online User');
    });

    test('loginAsOfflineUser persists offline identity', () async {
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();

      await service.loginAsOfflineUser();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value?.isOffline, true);
      expect(prefs.getString('user_type'), 'offline');
      expect(prefs.getString('user_email'), 'offline@ficshelf.local');
    });

    test('loginWithSupabaseUser maps the current auth user and persists it', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();

      await service.loginWithSupabaseUser();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value?.isOnline, true);
      expect(service.currentUser.value?.name, 'Supa User');
      expect(prefs.getString('user_type'), 'online');
      expect(prefs.getString('user_id'), 'supabase-user');
    });

    test('loginWithSupabaseUser throws when no Supabase user exists', () async {
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();

      await expectLater(service.loginWithSupabaseUser, throwsException);
    });

    test('logout clears persisted state and deletes local data', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      await service.loginWithSupabaseUser();
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Stored Fic'));

      await service.logout();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value, isNull);
      expect(supabase.auth.currentUser, isNull);
      expect(await db.select(db.fics).get(), isEmpty);
      expect(prefs.getString('user_type'), isNull);
      expect(syncService.clearSyncStateCalls, 1);
      expect(syncService.abortCalls, 1);
    });

    test('switching to a different online account wipes local data', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Accounts Fic'));

      final firstLogin = AppUser(
        id: 'other-online-user',
        email: 'first@example.com',
        name: null,
        createdAt: DateTime(2024, 1, 1),
        type: .online,
      );
      SharedPreferences.setMockInitialValues({
        'user_type': 'online',
        'user_id': firstLogin.id,
        'user_email': firstLogin.email,
        'user_created_at': firstLogin.createdAt.toIso8601String(),
      });
      final service2 = UserService(db.ficsDao, syncService, supabase);
      await service2.initialize();

      expect(service2.currentUser.value?.id, 'other-online-user');
      await service2.loginWithSupabaseUser();
      final prefs = await SharedPreferences.getInstance();

      expect(service2.currentUser.value?.id, 'supabase-user');
      expect(prefs.getString('user_id'), 'supabase-user');
      expect(await db.select(db.fics).get(), isEmpty);
      expect(syncService.abortCalls, 1);
      expect(syncService.clearSyncStateCalls, 1);
    });

    test('logging in again as the same online account keeps local data', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      await service.loginWithSupabaseUser();
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Keep Fic'));

      await service.loginWithSupabaseUser();

      expect(await db.select(db.fics).get(), hasLength(1));
      expect(syncService.abortCalls, 0);
    });
  });
  group('UserService onlineUserId', () {
    test('is null with no user, and null for an offline user', () async {
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      expect(service.onlineUserId, isNull);

      await service.loginAsOfflineUser();
      expect(service.onlineUserId, isNull);
    });

    test('exposes the id for an online user', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      await service.loginWithSupabaseUser();

      expect(service.onlineUserId, 'supabase-user');
    });

    test('returns null again after logout', () async {
      await seedSupabaseUser();
      final service = UserService(db.ficsDao, syncService, supabase);
      await service.initialize();
      await service.loginWithSupabaseUser();
      expect(service.onlineUserId, 'supabase-user');

      await service.logout();

      expect(service.onlineUserId, isNull);
    });
  });
}
