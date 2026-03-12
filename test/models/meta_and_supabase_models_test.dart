import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:ficshelf/models/supabase_fic.dart';
import 'package:ficshelf/models/supabase_fic_shelf.dart';
import 'package:ficshelf/models/supabase_shelf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/test_harness.dart';

void main() {
  group('Meta', () {
    test('parses FanFiction.net tags from fandom, genres, and characters', () {
      final meta = Meta.fromJson({
        'author': 'Author',
        'source': 'https://www.fanfiction.net/s/123',
        'title': 'FFN Fic',
        'words': 1000,
        'created': '2024-01-01T00:00:00.000',
        'updated': '2024-01-02T00:00:00.000',
        'rawExtendedMeta': {
          'raw_fandom': 'Harry Potter',
          'genres': 'Adventure/Romance',
          'characters': 'Harry Potter, [Ginny Weasley, Hermione Granger], Ron Weasley',
        },
      });

      expect(
        meta.tags,
        containsAll([
          'Harry Potter',
          'Adventure',
          'Romance',
          'Harry Potter',
          'Ginny Weasley/Hermione Granger',
          'Ron Weasley',
        ]),
      );
    });

    test('parses AO3 and SIYE tags and round-trips scalar fields', () {
      final ao3 = Meta.fromJson({
        'author': 'AO3 Author',
        'authorUrl': 'https://archiveofourown.org/users/test',
        'chapters': 12,
        'created': '2024-02-01T00:00:00.000',
        'description': 'Summary',
        'source': 'https://archiveofourown.org/works/1',
        'status': 'complete',
        'title': 'AO3 Fic',
        'updated': '2024-02-02T00:00:00.000',
        'words': 2500,
        'rawExtendedMeta': {
          'fandom': ['Fandom'],
          'freeform': ['Trope'],
          'relationship': ['A/B'],
          'character': ['Hero'],
          'category': ['M/M'],
        },
      });
      final siye = Meta.fromJson({
        'author': 'SIYE Author',
        'source': 'https://www.siye.co.uk/viewstory.php?sid=1',
        'title': 'SIYE Fic',
        'words': 500,
        'created': '2024-02-03T00:00:00.000',
        'updated': '2024-02-04T00:00:00.000',
      });

      expect(ao3.tags, ['Fandom', 'Trope', 'A/B', 'Hero', 'M/M']);
      expect(siye.tags, ['Harry Potter', 'Harry Potter/Ginny Weasley']);
      expect(ao3.toJson()['title'], 'AO3 Fic');
      expect(ao3.toJson()['authorUrl'], 'https://archiveofourown.org/users/test');
    });

    test('returns empty tags for unsupported hosts', () {
      final meta = Meta.fromJson({
        'author': 'Author',
        'source': 'https://example.com/story',
        'title': 'Other Fic',
        'words': 10,
        'created': '2024-02-05T00:00:00.000',
        'updated': '2024-02-06T00:00:00.000',
      });

      expect(meta.tags, isEmpty);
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
