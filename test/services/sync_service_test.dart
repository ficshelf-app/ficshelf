import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

class RecordingErrorReporter extends ErrorReporter {
  int logCalls = 0;

  @override
  void log(dynamic error, StackTrace? stackTrace) {
    logCalls++;
  }
}

void main() {
  late Database db;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late RecordingErrorReporter errorReporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = createInMemoryDatabase();
    mockHttpClient = MockSupabaseHttpClient();
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    errorReporter = RecordingErrorReporter();
  });

  tearDown(() async {
    await db.close();
    mockHttpClient.reset();
  });

  Future<void> seedAuthUser(String userId) async {
    final user = User(
      id: userId,
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      email: '$userId@example.com',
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

  group('SyncService sync orchestration', () {
    test('sync uploads local records, downloads remote records, and persists lastSyncAt', () async {
      final service = await SyncService.create(db.ficsDao, db.shelvesDao, supabase, errorReporter);

      final localFic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'local-fic', title: 'Local Fic'),
      );
      final localShelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(id: const Value('local-shelf'), name: 'Local Shelf'),
      );
      await db.shelvesDao.assignFicToShelf(localFic.id, localShelf.id);

      await supabase
          .from('fics')
          .insert(
            createTestSupabaseFic(id: 'remote-fic', userId: 'user-1', title: 'Remote Fic').toJson(),
          );
      await supabase.from('shelves').insert({
        'id': 'remote-shelf',
        'user_id': 'user-1',
        'name': 'Remote Shelf',
        'modified_at': DateTime.now().toUtc().toIso8601String(),
      });
      await supabase.from('fic_shelves').insert({
        'fic_id': 'remote-fic',
        'shelf_id': 'remote-shelf',
        'user_id': 'user-1',
        'modified_at': DateTime.now().toUtc().toIso8601String(),
      });

      final syncedCount = await service.sync('user-1');

      expect(syncedCount, greaterThanOrEqualTo(6));
      expect(service.lastSyncAt.value, isNot(equals(null)));
      expect(service.isSyncing.value, false);
      expect((await db.select(db.fics).get()).any((fic) => fic.id == 'remote-fic'), true);
      expect((await supabase.from('shelves').select().eq('id', 'local-shelf')), isNotEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('last_sync_at'), isNot(equals(null)));
    });

    test('incremental sync only picks up records modified after lastSyncAt', () async {
      final lastSyncAt = DateTime.utc(2024, 2, 1);
      SharedPreferences.setMockInitialValues({'last_sync_at': lastSyncAt.toIso8601String()});
      final service = await SyncService.create(db.ficsDao, db.shelvesDao, supabase, errorReporter);

      await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'old-local', title: 'Old Local', modifiedAt: .utc(2024, 1, 1)),
      );
      await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'new-local', title: 'New Local', modifiedAt: .utc(2024, 3, 1)),
      );

      await supabase.from('fics').insert({
        ...createTestSupabaseFic(
          id: 'old-remote',
          userId: 'user-1',
          title: 'Old Remote',
          modifiedAt: .utc(2024, 1, 15),
        ).toJson(),
      });
      await supabase.from('fics').insert({
        ...createTestSupabaseFic(
          id: 'new-remote',
          userId: 'user-1',
          title: 'New Remote',
          modifiedAt: .utc(2024, 3, 15),
        ).toJson(),
      });

      final syncedCount = await service.sync('user-1');
      final localFics = await db.select(db.fics).get();
      final remoteFics = await supabase.from('fics').select();

      expect(syncedCount, 2);
      expect(localFics.any((fic) => fic.id == 'new-remote'), true);
      expect(localFics.any((fic) => fic.id == 'old-remote'), false);
      expect(remoteFics.any((fic) => fic['id'] == 'new-local'), true);
      expect(remoteFics.any((fic) => fic['id'] == 'old-local'), false);
    });

    test('logs and swallows sync failures', () async {
      final errorClient = MockSupabaseHttpClient(
        postgrestExceptionTrigger: (_, table, _, type) {
          if (table == 'fics' && type == .select) {
            throw const PostgrestException(message: 'boom', code: '500');
          }
        },
      );
      final failingSupabase = SupabaseClient(
        'https://test.supabase.co',
        'test-anon-key',
        httpClient: errorClient,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final service = await SyncService.create(
        db.ficsDao,
        db.shelvesDao,
        failingSupabase,
        errorReporter,
      );

      final syncedCount = await service.sync('user-1');

      expect(syncedCount, 0);
      expect(errorReporter.logCalls, 1);
      expect(service.isSyncing.value, false);
    });
  });

  group('SyncService destructive helpers', () {
    test('delete helpers remove local and remote data', () async {
      await seedAuthUser('user-1');
      final service = await SyncService.create(db.ficsDao, db.shelvesDao, supabase, errorReporter);

      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-a', title: 'A'));
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-b', title: 'B', isDeleted: true));
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-a', userId: 'user-1').toJson());
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-b', userId: 'user-1', isDeleted: true).toJson());

      await service.permanentlyDeleteFic('fic-a');
      expect(await db.ficsDao.queryFic('fic-a').getSingleOrNull(), equals(null));
      expect(await supabase.from('fics').select().eq('id', 'fic-a'), isEmpty);

      await service.permanentlyDeleteAllDeleted();
      expect(await db.select(db.fics).get(), isEmpty);
      expect(await supabase.from('fics').select().eq('is_deleted', true), isEmpty);

      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-c', title: 'C'));
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-c', userId: 'user-1').toJson());

      await service.deleteAllFics();
      expect(await db.select(db.fics).get(), isEmpty);
      expect(await supabase.from('fics').select(), isEmpty);
    });

    test('clearSyncState resets stored sync timestamp', () async {
      final service = await SyncService.create(db.ficsDao, db.shelvesDao, supabase, errorReporter);
      await service.sync('user-1');

      await service.clearSyncState();

      final prefs = await SharedPreferences.getInstance();
      expect(service.lastSyncAt.value, equals(null));
      expect(prefs.getString('last_sync_at'), equals(null));
    });
  });
}
