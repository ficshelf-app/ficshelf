import 'dart:convert';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

class RecordingSyncService extends Fake implements SyncService {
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

class CountingFicfetch extends FicfetchClient {
  new() : super(MockClient((_) async => http.Response('', 500)));
  int downloadCalls = 0;

  @override
  Future<FicEpub> downloadEpub(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    Duration chapterDelay = const Duration(seconds: 1),
    Uint8List? coverImage,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    downloadCalls++;
    return FicEpub(bytes: Uint8List.fromList([1]), fileName: 'Fic.epub');
  }
}

SupabaseClient _supabaseClient(http.Client httpClient) => SupabaseClient(
  'https://test.supabase.co',
  'test-anon-key',
  httpClient: httpClient,
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

void main() {
  late Database db;
  late RecordingSyncService syncService;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late TestSecureSettingsStore secureStore;
  late Settings settings;
  late CountingFicfetch ficfetch;
  late MetadataService metadata;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = createInMemoryDatabase();
    syncService = RecordingSyncService();
    mockHttpClient = MockSupabaseHttpClient();
    supabase = _supabaseClient(mockHttpClient);
    secureStore = TestSecureSettingsStore();
    settings = Settings(localAuth: TestLocalAuthentication(false), secureStore: secureStore);
    await settings.initialize();
    ficfetch = CountingFicfetch();
    metadata = MetadataService(settings, ficfetch);
  });

  tearDown(() async {
    await db.close();
  });

  UserService makeService([SupabaseClient? client]) =>
      UserService(db, syncService, client ?? supabase, settings, metadata, ErrorReporter());

  Future<void> seedSupabaseUser([SupabaseClient? client, String? name = 'Supa User']) async {
    final user = User(
      id: 'supabase-user',
      appMetadata: const {},
      userMetadata: {'name': ?name},
      aud: 'authenticated',
      email: 'user@example.com',
      createdAt: DateTime(2024).toIso8601String(),
    );

    await (client ?? supabase).auth.setInitialSession(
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
      final offlineService = makeService();
      await offlineService.initialize();
      expect(offlineService.currentUser.value?.isOffline, true);

      SharedPreferences.setMockInitialValues({
        'user_type': 'online',
        'user_id': 'online-user',
        'user_email': 'online@example.com',
        'user_name': 'Online User',
        'user_created_at': DateTime(2024, 2, 2).toIso8601String(),
      });
      final onlineService = makeService();
      await onlineService.initialize();

      expect(onlineService.currentUser.value?.isOnline, true);
      expect(onlineService.currentUser.value?.id, 'online-user');
      expect(onlineService.currentUser.value?.name, 'Online User');
    });

    test('loginAsOfflineUser persists offline identity', () async {
      final service = makeService();
      await service.initialize();

      await service.loginAsOfflineUser();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value?.isOffline, true);
      expect(prefs.getString('user_type'), 'offline');
      expect(prefs.getString('user_email'), 'offline@ficshelf.local');
    });

    test('loginWithSupabaseUser maps the current auth user and persists it', () async {
      await seedSupabaseUser();
      final service = makeService();
      await service.initialize();

      await service.loginWithSupabaseUser();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value?.isOnline, true);
      expect(service.currentUser.value?.name, 'Supa User');
      expect(prefs.getString('user_type'), 'online');
      expect(prefs.getString('user_id'), 'supabase-user');
    });

    test('loginWithSupabaseUser throws when no Supabase user exists', () async {
      final service = makeService();
      await service.initialize();

      await expectLater(service.loginWithSupabaseUser, throwsException);
    });

    test('logout clears persisted state and deletes local data', () async {
      await seedSupabaseUser();
      final service = makeService();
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

    test('logout forgets integration secrets and the cached download', () async {
      await seedSupabaseUser();
      final service = makeService();
      await service.initialize();
      await service.loginWithSupabaseUser();
      await settings.saveBookFusionApiKey('bf-key');
      await settings.saveAo3Credentials(username: 'user', password: 'pw');
      await settings.saveAo3Session('ao3-token');
      await settings.saveFfnCredentials(email: 'me@example.com', password: 'pw');
      await settings.saveFfnSession('ffn-token');
      final uri = Uri.parse('https://archiveofourown.org/works/1');
      await metadata.downloadFic(uri);
      await metadata.downloadFic(uri);
      expect(ficfetch.downloadCalls, 1);

      await service.logout();

      expect(secureStore.values, isEmpty);
      expect(settings.hasBookFusionApiKey.value, isFalse);
      expect(settings.hasAo3SessionToken.value, isFalse);
      expect(settings.hasFfnSession.value, isFalse);
      await metadata.downloadFic(uri);
      expect(ficfetch.downloadCalls, 2);
    });

    test('logout still wipes local data when signing out fails offline', () async {
      final offline = _supabaseClient(
        MockClient((_) async => throw http.ClientException('offline')),
      );
      await seedSupabaseUser(offline);
      final service = makeService(offline);
      await service.initialize();
      await service.loginWithSupabaseUser();
      await settings.saveBookFusionApiKey('bf-key');
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Stored Fic'));

      await service.logout();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value, isNull);
      expect(prefs.getString('user_type'), isNull);
      expect(await db.select(db.fics).get(), isEmpty);
      expect(secureStore.values, isEmpty);
    });

    test('deleteAccount calls the server then runs the full logout', () async {
      final paths = <String>[];
      final client = _supabaseClient(
        MockClient((request) async {
          paths.add(request.url.path);
          return http.Response(
            'null',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      await seedSupabaseUser(client);
      final service = makeService(client);
      await service.initialize();
      await service.loginWithSupabaseUser();
      await settings.saveBookFusionApiKey('bf-key');
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Stored Fic'));

      await service.deleteAccount();

      expect(paths.first, '/rest/v1/rpc/delete_user');
      expect(service.currentUser.value, isNull);
      expect(await db.select(db.fics).get(), isEmpty);
      expect(secureStore.values, isEmpty);
      expect(syncService.clearSyncStateCalls, 1);
    });

    test('a nameless account replacing a named one drops the stale name', () async {
      await seedSupabaseUser(null, null);
      SharedPreferences.setMockInitialValues({'user_name': 'Old Name'});
      final service = makeService();
      await service.initialize();

      await service.loginWithSupabaseUser();

      final prefs = await SharedPreferences.getInstance();
      expect(service.currentUser.value?.name, isNull);
      expect(prefs.getString('user_name'), isNull);
    });

    test('switching to a different online account wipes local data', () async {
      await seedSupabaseUser();
      final service = makeService();
      await service.initialize();
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Accounts Fic'));

      final firstLogin = AppUser(
        id: 'other-online-user',
        email: 'first@example.com',
        createdAt: DateTime(2024),
        type: .online,
      );
      SharedPreferences.setMockInitialValues({
        'user_type': 'online',
        'user_id': firstLogin.id,
        'user_email': firstLogin.email,
        'user_created_at': firstLogin.createdAt.toIso8601String(),
      });
      final service2 = makeService();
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
      final service = makeService();
      await service.initialize();
      await service.loginWithSupabaseUser();
      await db.ficsDao.createFic(createTestFicsCompanion(title: 'Keep Fic'));

      await service.loginWithSupabaseUser();

      expect(await db.select(db.fics).get(), hasLength(1));
      expect(syncService.abortCalls, 0);
    });
  });
}
