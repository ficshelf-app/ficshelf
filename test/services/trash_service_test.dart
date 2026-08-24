import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_supabase_http_client/mock_supabase_http_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

Future<void> seedAuthUser(SupabaseClient supabase, String userId) async {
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
      'access_token': 'test-token',
      'refresh_token': 'test-refresh',
      'expires_in': 3600,
      'token_type': 'bearer',
      'user': user.toJson(),
    }),
  );
}

void main() {
  late Database db;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late TrashService service;

  setUp(() async {
    db = createInMemoryDatabase();
    mockHttpClient = MockSupabaseHttpClient();
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    service = TrashService(db.ficsDao, supabase);
    await seedAuthUser(supabase, 'user-1');
  });

  tearDown(() async {
    await db.close();
    mockHttpClient.reset();
  });

  group('TrashService', () {
    test('permanent fic delete clears local assignments before deleting the fic', () async {
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-a', title: 'A'));
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(id: const Value('shelf-a'), name: 'Shelf A'),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-a', userId: 'user-1').toJson());

      await service.permanentlyDeleteFic(fic.id);

      expect(await db.ficsDao.queryFic(fic.id).getSingleOrNull(), isNull);
      expect(await db.shelvesDao.getAllFicShelvesForSync(), isEmpty);
      expect(await supabase.from('fics').select().eq('id', 'fic-a'), isEmpty);
    });

    test('deleteAllFics clears local and remote fics for the active user', () async {
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-b', title: 'B'));
      await supabase.from('fics').insert([
        createTestSupabaseFic(id: 'fic-b', userId: 'user-1').toJson(),
        createTestSupabaseFic(id: 'fic-c', userId: 'user-2').toJson(),
      ]);

      await service.deleteAllFics();

      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
      expect(await supabase.from('fics').select().eq('user_id', 'user-1'), isEmpty);
      expect(await supabase.from('fics').select().eq('id', 'fic-c'), isNotEmpty);
    });

    test('permanentlyDeleteAllDeleted clears tombstones everywhere', () async {
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-d', title: 'D', isDeleted: true));
      await supabase
          .from('fics')
          .insert(createTestSupabaseFic(id: 'fic-d', userId: 'user-1', isDeleted: true).toJson());

      await service.permanentlyDeleteAllDeleted();

      expect(await db.ficsDao.queryDeleted().get(), isEmpty);
      expect(await supabase.from('fics').select().eq('is_deleted', true), isEmpty);
    });
  });
}
