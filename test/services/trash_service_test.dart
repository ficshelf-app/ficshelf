import 'dart:convert';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/supabase_milestone_unlock.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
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
    createdAt: DateTime(2024).toIso8601String(),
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

SupabaseMilestoneUnlock remoteUnlock(String userId) => SupabaseMilestoneUnlock(
  milestoneId: 'fics_1',
  userId: userId,
  unlockedAt: DateTime.utc(2024),
  modifiedAt: DateTime.utc(2024),
);

void main() {
  late Database db;
  late MockSupabaseHttpClient mockHttpClient;
  late SupabaseClient supabase;
  late TrashService service;
  late bool remoteFails;

  setUp(() async {
    db = createInMemoryDatabase();
    remoteFails = false;
    mockHttpClient = MockSupabaseHttpClient(
      postgrestExceptionTrigger: (schema, table, data, type) {
        if (remoteFails) throw const PostgrestException(message: 'boom', code: '500');
      },
    );
    supabase = SupabaseClient(
      'https://test.supabase.co',
      'test-anon-key',
      httpClient: mockHttpClient,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    service = TrashService(db.ficsDao, supabase, ErrorReporter());
  });

  tearDown(() async {
    await db.close();
    mockHttpClient.reset();
  });

  group('TrashService.deleteAllFics', () {
    test('clears local fics and unlocks and the signed-in users remote unlocks', () async {
      await seedAuthUser(supabase, 'user-1');
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-b', title: 'B'));
      await db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024));
      await supabase.from('milestone_unlocks').insert([
        remoteUnlock('user-1').toJson(),
        remoteUnlock('user-2').toJson(),
      ]);

      await service.deleteAllFics();

      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
      expect(await db.milestonesDao.queryUnlocks().get(), isEmpty);
      expect(await db.ficsDao.getAllPurgesForSync(), hasLength(1));
      expect(await supabase.from('milestone_unlocks').select().eq('user_id', 'user-1'), isEmpty);
      expect(await supabase.from('milestone_unlocks').select().eq('user_id', 'user-2'), isNotEmpty);
    });

    test('clears the library without a session', () async {
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-b', title: 'B'));

      await service.deleteAllFics();

      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
    });

    test('clears the library when the remote unlock delete fails', () async {
      await seedAuthUser(supabase, 'user-1');
      await db.ficsDao.createFic(createTestFicsCompanion(id: 'fic-b', title: 'B'));
      remoteFails = true;

      await service.deleteAllFics();

      expect(await db.ficsDao.getAllFicsForSync(), isEmpty);
    });
  });
}
