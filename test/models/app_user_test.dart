import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AppUser', () {
    test('offline factory and Supabase user mapping work', () {
      final offline = AppUser.createOfflineUser();
      final supabaseUser = User(
        id: 'user-1',
        appMetadata: const {},
        userMetadata: const {'name': 'Mapped User'},
        aud: 'authenticated',
        email: 'mapped@example.com',
        createdAt: DateTime(2024, 3).toIso8601String(),
      );
      final mapped = AppUser.fromSupabaseUser(supabaseUser);

      expect(offline.isOffline, true);
      expect(mapped.isOnline, true);
      expect(mapped.email, 'mapped@example.com');
      expect(mapped.name, 'Mapped User');
    });
  });
}
