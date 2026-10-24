import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('Meta', () {
    test('fromJson maps FicFetch fields when every field is present', () {
      final meta = Meta.fromJson({
        'title': 'Example Fic',
        'author': 'Author',
        'url': 'https://archiveofourown.org/works/1',
        'word_count': 1234,
        'chapter_count': 12,
        'created_date': '2024-01-01',
        'updated_date': '2024-01-02',
        'status': 'Completed',
        'tags': ['Fandom', 'Trope', 'Hero'],
        'description': 'Summary',
      });

      expect(meta.title, 'Example Fic');
      expect(meta.author, 'Author');
      expect(meta.authorUrl, isNull);
      expect(meta.source, 'https://archiveofourown.org/works/1');
      expect(meta.words, 1234);
      expect(meta.chapters, 12);
      expect(meta.created, DateTime.parse('2024-01-01'));
      expect(meta.updated, DateTime.parse('2024-01-02'));
      expect(meta.status, 'complete');
      expect(meta.tags, ['Fandom', 'Trope', 'Hero']);
      expect(meta.description, 'Summary');
    });

    test('fromJson defaults word_count to 0 and tolerates nullables', () {
      final meta = Meta.fromJson({
        'title': 'Minimal',
        'author': 'Anonymous',
        'url': 'https://www.fanfiction.net/s/5782108/1/',
        'word_count': null,
        'chapter_count': null,
        'created_date': null,
        'updated_date': null,
        'status': 'Ongoing',
        'tags': <String>[],
        'description': null,
      });

      expect(meta.words, 0);
      expect(meta.chapters, isNull);
      expect(meta.created, isNull);
      expect(meta.updated, isNull);
      expect(meta.status, 'ongoing');
      expect(meta.tags, isEmpty);
      expect(meta.description, isNull);
    });

    test('returns empty tags for unsupported hosts', () {
      final meta = Meta.fromJson({
        'title': 'Other',
        'author': 'Author',
        'url': 'https://example.com/story',
        'word_count': 10,
        'chapter_count': null,
        'created_date': null,
        'updated_date': null,
        'status': null,
        'tags': <String>[],
        'description': null,
      });

      expect(meta.tags, isEmpty);
      expect(meta.status, isNull);
    });
  });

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
