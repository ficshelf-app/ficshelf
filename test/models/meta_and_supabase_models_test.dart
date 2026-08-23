import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/features/fics/data/meta.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/core/network/dto/supabase_fic_shelf.dart';
import 'package:ficshelf/core/network/dto/supabase_shelf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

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
        'tags': [],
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

    test('toJson round-trips scalar fields', () {
      final meta = Meta.fromJson({
        'title': 'Round',
        'author': 'Author',
        'url': 'https://archiveofourown.org/works/2',
        'word_count': 10,
        'chapter_count': 1,
        'created_date': '2024-02-05',
        'updated_date': '2024-02-06',
        'status': 'Completed',
        'tags': ['Fandom'],
        'description': 'Desc',
      });

      final json = meta.toJson();
      expect(json['title'], 'Round');
      expect(json['author'], 'Author');
      expect(json['authorUrl'], isNull);
      expect(json['source'], 'https://archiveofourown.org/works/2');
      expect(json['words'], 10);
      expect(json['chapters'], 1);
      expect(json['tags'], ['Fandom']);
      expect(json['status'], 'complete');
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
        'tags': [],
        'description': null,
      });

      expect(meta.tags, isEmpty);
      expect(meta.status, isNull);
    });
  });

  group('AppUser', () {
    test('offline factory, copyWith, and Supabase user mapping work', () {
      final offline = AppUser.createOfflineUser();
      final copied = offline.copyWith(name: 'Different');
      final supabaseUser = User(
        id: 'user-1',
        appMetadata: const {},
        userMetadata: const {'name': 'Mapped User'},
        aud: 'authenticated',
        email: 'mapped@example.com',
        createdAt: DateTime(2024, 3, 1).toIso8601String(),
      );
      final mapped = AppUser.fromSupabaseUser(supabaseUser);

      expect(offline.isOffline, true);
      expect(copied.name, 'Different');
      expect(mapped.isOnline, true);
      expect(mapped.email, 'mapped@example.com');
      expect(mapped.name, 'Mapped User');
    });
  });

  group('Supabase model mapping', () {
    test('SupabaseFic parses json and round-trips to Fic', () {
      final json = createTestSupabaseFic(
        id: 'fic-1',
        userId: 'user-1',
        title: 'Supabase Fic',
        tags: '["tag"]',
      ).toJson();

      final supabaseFic = SupabaseFic.fromJson(json);
      final fic = supabaseFic.toFic();
      final roundTrip = SupabaseFic.fromFic(fic, 'user-1');

      expect(supabaseFic.id, 'fic-1');
      expect(fic.title, 'Supabase Fic');
      expect(roundTrip.toJson()['tags'], '["tag"]');
    });

    test('SupabaseShelf parses json and round-trips to Shelf', () {
      final shelf = createTestShelf(id: 'shelf-1', name: 'Shelf', icon: 'favorite');
      final json = SupabaseShelf.fromShelf(shelf, 'user-1').toJson();

      final supabaseShelf = SupabaseShelf.fromJson(json);
      final localShelf = supabaseShelf.toShelf();

      expect(supabaseShelf.userId, 'user-1');
      expect(localShelf.icon, 'favorite');
      expect(SupabaseShelf.fromShelf(localShelf, 'user-1').toJson()['name'], 'Shelf');
    });

    test('SupabaseFicShelf parses and serializes assignments', () {
      final assignment = SupabaseFicShelf.fromJson({
        'fic_id': 'fic-1',
        'shelf_id': 'shelf-1',
        'user_id': 'user-1',
        'modified_at': DateTime(2024, 4, 1).toIso8601String(),
      });

      expect(assignment.ficId, 'fic-1');
      expect(assignment.toJson()['shelf_id'], 'shelf-1');
    });
  });
}
