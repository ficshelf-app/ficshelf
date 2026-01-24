import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/supabase_fic.dart';

void main() {
  group('SupabaseFic Construction Tests', () {
    test('Create with all fields', () {
      final fic = SupabaseFic(
        id: 'test-id-1',
        userId: 'user-id-1',
        title: 'Test Title',
        author: 'Test Author',
        words: 1000,
        source: 'https://example.com',
        description: 'Test Description',
        chapters: 10,
        status: 'ongoing',
        readStatus: 'reading',
        readChapter: 5,
        rating: 4,
        review: 'Test Review',
        tags: jsonEncode(['tag1', 'tag2']),
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 2),
        addedAt: DateTime(2024, 1, 3),
        finishedAt: DateTime(2024, 1, 4),
        modifiedAt: DateTime(2024, 1, 5),
        isDeleted: false,
      );

      expect(fic.id, 'test-id-1');
      expect(fic.userId, 'user-id-1');
      expect(fic.title, 'Test Title');
      expect(fic.author, 'Test Author');
      expect(fic.words, 1000);
      expect(fic.source, 'https://example.com');
      expect(fic.description, 'Test Description');
      expect(fic.chapters, 10);
      expect(fic.status, 'ongoing');
      expect(fic.readStatus, 'reading');
      expect(fic.readChapter, 5);
      expect(fic.rating, 4);
      expect(fic.review, 'Test Review');
      expect(fic.tags, jsonEncode(['tag1', 'tag2']));
      expect(fic.createdAt, DateTime(2024, 1, 1));
      expect(fic.updatedAt, DateTime(2024, 1, 2));
      expect(fic.addedAt, DateTime(2024, 1, 3));
      expect(fic.finishedAt, DateTime(2024, 1, 4));
      expect(fic.modifiedAt, DateTime(2024, 1, 5));
      expect(fic.isDeleted, false);
    });

    test('Create with minimal required fields', () {
      final fic = SupabaseFic(
        id: 'test-id-2',
        userId: 'user-id-2',
        title: 'Minimal Title',
        author: 'Minimal Author',
        words: 500,
        status: 'complete',
        readStatus: 'unread',
        tags: '[]',
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      expect(fic.id, 'test-id-2');
      expect(fic.userId, 'user-id-2');
      expect(fic.title, 'Minimal Title');
      expect(fic.author, 'Minimal Author');
      expect(fic.words, 500);
      expect(fic.source, null);
      expect(fic.description, null);
      expect(fic.chapters, null);
      expect(fic.status, 'complete');
      expect(fic.readStatus, 'unread');
      expect(fic.readChapter, null);
      expect(fic.rating, null);
      expect(fic.review, null);
      expect(fic.tags, '[]');
      expect(fic.createdAt, null);
      expect(fic.updatedAt, null);
      expect(fic.finishedAt, null);
      expect(fic.isDeleted, false);
    });

    test('Create with empty tags array', () {
      final fic = SupabaseFic(
        id: 'test-id-3',
        userId: 'user-id-3',
        title: 'Empty Tags',
        author: 'Test Author',
        words: 100,
        status: 'ongoing',
        readStatus: 'unread',
        tags: '[]',
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      expect(fic.tags, '[]');
    });
  });

  group('SupabaseFic Serialization Tests', () {
    test('toJson produces correct JSON structure', () {
      final fic = SupabaseFic(
        id: 'test-id-1',
        userId: 'user-id-1',
        title: 'Test Title',
        author: 'Test Author',
        words: 1000,
        source: 'https://example.com',
        description: 'Test Description',
        chapters: 10,
        status: 'ongoing',
        readStatus: 'reading',
        readChapter: 5,
        rating: 4,
        review: 'Test Review',
        tags: jsonEncode(['tag1', 'tag2']),
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 2),
        addedAt: DateTime(2024, 1, 3),
        finishedAt: DateTime(2024, 1, 4),
        modifiedAt: DateTime(2024, 1, 5),
        isDeleted: false,
      );

      final json = fic.toJson();

      expect(json['id'], 'test-id-1');
      expect(json['user_id'], 'user-id-1');
      expect(json['title'], 'Test Title');
      expect(json['author'], 'Test Author');
      expect(json['words'], 1000);
      expect(json['source'], 'https://example.com');
      expect(json['description'], 'Test Description');
      expect(json['chapters'], 10);
      expect(json['status'], 'ongoing');
      expect(json['read_status'], 'reading');
      expect(json['read_chapter'], 5);
      expect(json['rating'], 4);
      expect(json['review'], 'Test Review');
      expect(json['tags'], jsonEncode(['tag1', 'tag2']));
      expect(json['created_at'], DateTime(2024, 1, 1).toIso8601String());
      expect(json['updated_at'], DateTime(2024, 1, 2).toIso8601String());
      expect(json['added_at'], DateTime(2024, 1, 3).toIso8601String());
      expect(json['finished_at'], DateTime(2024, 1, 4).toIso8601String());
      expect(json['modified_at'], DateTime(2024, 1, 5).toIso8601String());
      expect(json['is_deleted'], false);
    });

    test('fromJson correctly parses JSON', () {
      final json = {
        'id': 'test-id-1',
        'user_id': 'user-id-1',
        'title': 'Test Title',
        'author': 'Test Author',
        'words': 1000,
        'source': 'https://example.com',
        'description': 'Test Description',
        'chapters': 10,
        'status': 'ongoing',
        'read_status': 'reading',
        'read_chapter': 5,
        'rating': 4,
        'review': 'Test Review',
        'tags': jsonEncode(['tag1', 'tag2']),
        'created_at': '2024-01-01T00:00:00.000Z',
        'updated_at': '2024-01-02T00:00:00.000Z',
        'added_at': '2024-01-03T00:00:00.000Z',
        'finished_at': '2024-01-04T00:00:00.000Z',
        'modified_at': '2024-01-05T00:00:00.000Z',
        'is_deleted': false,
      };

      final fic = SupabaseFic.fromJson(json);

      expect(fic.id, 'test-id-1');
      expect(fic.userId, 'user-id-1');
      expect(fic.title, 'Test Title');
      expect(fic.author, 'Test Author');
      expect(fic.words, 1000);
      expect(fic.source, 'https://example.com');
      expect(fic.description, 'Test Description');
      expect(fic.chapters, 10);
      expect(fic.status, 'ongoing');
      expect(fic.readStatus, 'reading');
      expect(fic.readChapter, 5);
      expect(fic.rating, 4);
      expect(fic.review, 'Test Review');
      expect(fic.tags, jsonEncode(['tag1', 'tag2']));
      expect(fic.createdAt, isNotNull);
      expect(fic.updatedAt, isNotNull);
      expect(fic.addedAt, isNotNull);
      expect(fic.finishedAt, isNotNull);
      expect(fic.modifiedAt, isNotNull);
      expect(fic.isDeleted, false);
    });

    test('Handle null optional fields in fromJson', () {
      final json = {
        'id': 'test-id-nulls',
        'user_id': 'user-id-nulls',
        'title': 'Test Title',
        'author': 'Test Author',
        'words': 500,
        'status': 'complete',
        'read_status': 'unread',
        'tags': '[]',
        'added_at': '2024-01-03T00:00:00.000Z',
        'modified_at': '2024-01-05T00:00:00.000Z',
        'is_deleted': false,
      };

      final fic = SupabaseFic.fromJson(json);

      expect(fic.source, null);
      expect(fic.description, null);
      expect(fic.chapters, null);
      expect(fic.readChapter, null);
      expect(fic.rating, null);
      expect(fic.review, null);
      expect(fic.createdAt, null);
      expect(fic.updatedAt, null);
      expect(fic.finishedAt, null);
      expect(fic.isDeleted, false);
    });

    test('Handle empty tags array in fromJson', () {
      final json = {
        'id': 'test-id-empty-tags',
        'user_id': 'user-id-empty-tags',
        'title': 'Test Title',
        'author': 'Test Author',
        'words': 100,
        'status': 'ongoing',
        'read_status': 'unread',
        'tags': '[]',
        'added_at': '2024-01-03T00:00:00.000Z',
        'modified_at': '2024-01-05T00:00:00.000Z',
        'is_deleted': false,
      };

      final fic = SupabaseFic.fromJson(json);

      expect(fic.tags, '[]');
    });
  });

  group('SupabaseFic Conversion Tests', () {
    test('fromFic converts Drift model correctly', () {
      final fic = Fic(
        id: 'fic-id-1',
        title: 'Fic Title',
        author: 'Fic Author',
        words: 2000,
        source: 'https://fic.example.com',
        description: 'Fic Description',
        chapters: 20,
        status: .ongoing,
        readStatus: .reading,
        readChapter: 10,
        rating: 5,
        review: 'Fic Review',
        tags: jsonEncode(['fic-tag1', 'fic-tag2']),
        createdAt: DateTime(2024, 2, 1),
        updatedAt: DateTime(2024, 2, 2),
        addedAt: DateTime(2024, 2, 3),
        finishedAt: DateTime(2024, 2, 4),
        modifiedAt: DateTime(2024, 2, 5),
        isDeleted: false,
      );

      final SupabaseFic supabaseFic = .fromFic(fic, 'user-id-1');

      expect(supabaseFic.id, 'fic-id-1');
      expect(supabaseFic.userId, 'user-id-1');
      expect(supabaseFic.title, 'Fic Title');
      expect(supabaseFic.author, 'Fic Author');
      expect(supabaseFic.words, 2000);
      expect(supabaseFic.source, 'https://fic.example.com');
      expect(supabaseFic.description, 'Fic Description');
      expect(supabaseFic.chapters, 20);
      expect(supabaseFic.status, 'ongoing');
      expect(supabaseFic.readStatus, 'reading');
      expect(supabaseFic.readChapter, 10);
      expect(supabaseFic.rating, 5);
      expect(supabaseFic.review, 'Fic Review');
      expect(supabaseFic.tags, jsonEncode(['fic-tag1', 'fic-tag2']));
      expect(supabaseFic.createdAt, DateTime(2024, 2, 1));
      expect(supabaseFic.updatedAt, DateTime(2024, 2, 2));
      expect(supabaseFic.addedAt, DateTime(2024, 2, 3));
      expect(supabaseFic.finishedAt, DateTime(2024, 2, 4));
      expect(supabaseFic.modifiedAt, DateTime(2024, 2, 5));
      expect(supabaseFic.isDeleted, false);
    });

    test('toFic produces correct Drift model', () {
      final supabaseFic = SupabaseFic(
        id: 'supabase-id-1',
        userId: 'user-id-1',
        title: 'Supabase Title',
        author: 'Supabase Author',
        words: 3000,
        source: 'https://supabase.example.com',
        description: 'Supabase Description',
        chapters: 30,
        status: 'complete',
        readStatus: 'finished',
        readChapter: 30,
        rating: 5,
        review: 'Supabase Review',
        tags: jsonEncode(['supa-tag1', 'supa-tag2']),
        createdAt: DateTime(2024, 3, 1),
        updatedAt: DateTime(2024, 3, 2),
        addedAt: DateTime(2024, 3, 3),
        finishedAt: DateTime(2024, 3, 4),
        modifiedAt: DateTime(2024, 3, 5),
        isDeleted: false,
      );

      final fic = supabaseFic.toFic();

      expect(fic.id, 'supabase-id-1');
      expect(fic.title, 'Supabase Title');
      expect(fic.author, 'Supabase Author');
      expect(fic.words, 3000);
      expect(fic.source, 'https://supabase.example.com');
      expect(fic.description, 'Supabase Description');
      expect(fic.chapters, 30);
      expect(fic.status, FicStatus.complete);
      expect(fic.readStatus, ReadStatus.finished);
      expect(fic.readChapter, 30);
      expect(fic.rating, 5);
      expect(fic.review, 'Supabase Review');
      expect(fic.tags, jsonEncode(['supa-tag1', 'supa-tag2']));
      expect(fic.createdAt, DateTime(2024, 3, 1));
      expect(fic.updatedAt, DateTime(2024, 3, 2));
      expect(fic.addedAt, DateTime(2024, 3, 3));
      expect(fic.finishedAt, DateTime(2024, 3, 4));
      expect(fic.modifiedAt, DateTime(2024, 3, 5));
      expect(fic.isDeleted, false);
    });

    test('Preserve all field values during round-trip conversion', () {
      final originalFic = Fic(
        id: 'round-trip-id',
        title: 'Round Trip Title',
        author: 'Round Trip Author',
        words: 1500,
        source: 'https://roundtrip.example.com',
        description: 'Round Trip Description',
        chapters: 15,
        status: .ongoing,
        readStatus: .reading,
        readChapter: 7,
        rating: 4,
        review: 'Round Trip Review',
        tags: jsonEncode(['tag-a', 'tag-b', 'tag-c']),
        createdAt: DateTime(2024, 4, 1),
        updatedAt: DateTime(2024, 4, 2),
        addedAt: DateTime(2024, 4, 3),
        finishedAt: DateTime(2024, 4, 4),
        modifiedAt: DateTime(2024, 4, 5),
        isDeleted: false,
      );

      final SupabaseFic supabaseFic = .fromFic(originalFic, 'user-id-1');
      final convertedFic = supabaseFic.toFic();

      expect(convertedFic.id, originalFic.id);
      expect(convertedFic.title, originalFic.title);
      expect(convertedFic.author, originalFic.author);
      expect(convertedFic.words, originalFic.words);
      expect(convertedFic.source, originalFic.source);
      expect(convertedFic.description, originalFic.description);
      expect(convertedFic.chapters, originalFic.chapters);
      expect(convertedFic.status, originalFic.status);
      expect(convertedFic.readStatus, originalFic.readStatus);
      expect(convertedFic.readChapter, originalFic.readChapter);
      expect(convertedFic.rating, originalFic.rating);
      expect(convertedFic.review, originalFic.review);
      expect(convertedFic.tags, originalFic.tags);
      expect(convertedFic.createdAt, originalFic.createdAt);
      expect(convertedFic.updatedAt, originalFic.updatedAt);
      expect(convertedFic.addedAt, originalFic.addedAt);
      expect(convertedFic.finishedAt, originalFic.finishedAt);
      expect(convertedFic.modifiedAt, originalFic.modifiedAt);
      expect(convertedFic.isDeleted, originalFic.isDeleted);
    });

    test('Handle enum conversions correctly', () {
      final fic = Fic(
        id: 'enum-test-id',
        title: 'Enum Test',
        author: 'Enum Author',
        words: 500,
        status: .complete,
        readStatus: .finished,
        tags: '[]',
        addedAt: .now(),
        modifiedAt: .now(),
        isDeleted: false,
      );

      final SupabaseFic supabaseFic = .fromFic(fic, 'user-id-1');

      expect(supabaseFic.status, 'complete');
      expect(supabaseFic.readStatus, 'finished');

      final convertedFic = supabaseFic.toFic();

      expect(convertedFic.status, FicStatus.complete);
      expect(convertedFic.readStatus, ReadStatus.finished);
    });
  });

  group('SupabaseFic Validation Tests', () {
    test('Required field validation', () {
      expect(
        () => SupabaseFic(
          id: '',
          userId: 'user-id',
          title: 'Title',
          author: 'Author',
          words: 100,
          status: 'ongoing',
          readStatus: 'unread',
          tags: '[]',
          addedAt: .now(),
          modifiedAt: .now(),
          isDeleted: false,
        ),
        returnsNormally,
      );

      expect(
        () => SupabaseFic(
          id: 'id',
          userId: '',
          title: 'Title',
          author: 'Author',
          words: 100,
          status: 'ongoing',
          readStatus: 'unread',
          tags: '[]',
          addedAt: .now(),
          modifiedAt: .now(),
          isDeleted: false,
        ),
        returnsNormally,
      );
    });

    test('Type validation for all fields', () {
      final fic = SupabaseFic(
        id: 'type-test-id',
        userId: 'type-test-user',
        title: 'Type Test Title',
        author: 'Type Test Author',
        words: 1000,
        source: 'https://test.com',
        description: 'Test Description',
        chapters: 10,
        status: 'ongoing',
        readStatus: 'reading',
        readChapter: 5,
        rating: 4,
        review: 'Test Review',
        tags: jsonEncode(['tag1']),
        createdAt: DateTime(2024, 5, 1),
        updatedAt: DateTime(2024, 5, 2),
        addedAt: DateTime(2024, 5, 3),
        finishedAt: DateTime(2024, 5, 4),
        modifiedAt: DateTime(2024, 5, 5),
        isDeleted: false,
      );

      expect(fic.id, isA<String>());
      expect(fic.userId, isA<String>());
      expect(fic.title, isA<String>());
      expect(fic.author, isA<String>());
      expect(fic.words, isA<int>());
      expect(fic.source, isA<String?>());
      expect(fic.description, isA<String?>());
      expect(fic.chapters, isA<int?>());
      expect(fic.status, isA<String>());
      expect(fic.readStatus, isA<String>());
      expect(fic.readChapter, isA<int?>());
      expect(fic.rating, isA<int?>());
      expect(fic.review, isA<String?>());
      expect(fic.tags, isA<String>());
      expect(fic.createdAt, isA<DateTime?>());
      expect(fic.updatedAt, isA<DateTime?>());
      expect(fic.addedAt, isA<DateTime>());
      expect(fic.finishedAt, isA<DateTime?>());
      expect(fic.modifiedAt, isA<DateTime>());
      expect(fic.isDeleted, isA<bool>());
    });
  });
}
