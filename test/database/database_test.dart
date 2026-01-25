import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Database database;

  setUp(() {
    database = Database(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  group('Database - Basic Operations', () {
    test('createFic - creates a new fic and returns it with generated ID', () async {
      final FicsCompanion fic = .insert(
        title: 'Test Fic',
        author: 'Test Author',
        words: 10000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);

      expect(created.id, isNotEmpty);
      expect(created.title, 'Test Fic');
      expect(created.author, 'Test Author');
      expect(created.words, 10000);
      expect(created.status, FicStatus.ongoing);
      expect(created.readStatus, ReadStatus.unread);
      expect(created.isDeleted, false);
    });

    test('createFic - handles optional fields', () async {
      final FicsCompanion fic = .insert(
        title: 'Complete Fic',
        author: 'Author Name',
        words: 50000,
        status: .complete,
        readStatus: .finished,
        chapters: const Value(20),
        description: const Value('A test description'),
        rating: const Value(5),
        review: const Value('Great fic!'),
      );

      final created = await database.ficsDao.createFic(fic);

      expect(created.chapters, 20);
      expect(created.description, 'A test description');
      expect(created.rating, 5);
      expect(created.review, 'Great fic!');
      expect(created.finishedAt, isNull);
    });

    test('createFic - handles tags as JSON', () async {
      final FicsCompanion fic = .insert(
        title: 'Tagged Fic',
        author: 'Tag Author',
        words: 5000,
        status: .ongoing,
        readStatus: .reading,
        tags: Value(jsonEncode(['action', 'adventure', 'romance'])),
      );

      final created = await database.ficsDao.createFic(fic);

      expect(created.tags, '["action","adventure","romance"]');
    });

    test('getFic - retrieves a fic by ID', () async {
      final FicsCompanion fic = .insert(
        title: 'Get Me',
        author: 'Finder',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);
      final retrieved = await database.ficsDao.getFic(created.id);

      expect(retrieved.id, created.id);
      expect(retrieved.title, 'Get Me');
    });

    test('getFic - throws error when fic does not exist', () async {
      expect(() => database.ficsDao.getFic('non-existent-id'), throwsA(isA<StateError>()));
    });

    test('updateFic - updates existing fic', () async {
      final FicsCompanion fic = .insert(
        title: 'Original Title',
        author: 'Original Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);

      await database.ficsDao.updateFic(
        FicsCompanion(
          id: Value(created.id),
          title: const Value('Updated Title'),
          author: const Value('Updated Author'),
          words: const Value(2000),
          status: const Value(.complete),
          readStatus: const Value(.finished),
          tags: Value(created.tags),
          addedAt: Value(created.addedAt),
          modifiedAt: Value(DateTime.now()),
          isDeleted: const Value(false),
        ),
      );

      final updated = await database.ficsDao.getFic(created.id);
      expect(updated.id, created.id);
      expect(updated.title, 'Updated Title');
      expect(updated.words, 2000);
      expect(updated.readStatus, ReadStatus.finished);
    });

    test('deleteFic - soft deletes a fic', () async {
      final FicsCompanion fic = .insert(
        title: 'To Delete',
        author: 'Deletable Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);
      final deleted = await database.ficsDao.deleteFic(created.id);

      expect(deleted.id, created.id);
      expect(deleted.isDeleted, true);

      final retrieved = await database.ficsDao.getFic(created.id);
      expect(retrieved.isDeleted, true);
    });

    test('permanentlyDeleteFic - removes fic from database', () async {
      final FicsCompanion fic = .insert(
        title: 'Gone Forever',
        author: 'Gone Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);
      await database.ficsDao.permanentlyDeleteFic(created.id);

      expect(() => database.ficsDao.getFic(created.id), throwsA(isA<StateError>()));
    });

    test('restoreFic - restores a soft-deleted fic', () async {
      final FicsCompanion fic = .insert(
        title: 'Restore Me',
        author: 'Restore Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      final created = await database.ficsDao.createFic(fic);
      await database.ficsDao.deleteFic(created.id);

      final restored = await database.ficsDao.restoreFic(created.id);
      expect(restored.isDeleted, false);

      final retrieved = await database.ficsDao.getFic(created.id);
      expect(retrieved.isDeleted, false);
    });
  });

  group('Database - Update Methods', () {
    test('updateRating - updates fic rating', () async {
      final FicsCompanion fic = .insert(
        title: 'Rated Fic',
        author: 'Rated Author',
        words: 1000,
        status: .ongoing,
        readStatus: .reading,
      );

      final created = await database.ficsDao.createFic(fic);
      final updated = await database.ficsDao.updateRating(created.id, 5);

      expect(updated.rating, 5);
    });

    test('updateRating - sets rating to null', () async {
      final FicsCompanion fic = .insert(
        title: 'Rated Fic',
        author: 'Rated Author',
        words: 1000,
        status: .ongoing,
        readStatus: .reading,
        rating: const Value(4),
      );

      final created = await database.ficsDao.createFic(fic);
      final updated = await database.ficsDao.updateRating(created.id, null);

      expect(updated.rating, isNull);
    });

    test('updateReadStatus - updates status to finished', () async {
      final FicsCompanion fic = .insert(
        title: 'Progress Fic',
        author: 'Progress Author',
        words: 1000,
        status: .ongoing,
        readStatus: .reading,
      );

      final created = await database.ficsDao.createFic(fic);
      final DateTime finishedAt = .now();
      final updated = await database.ficsDao.updateReadStatus(
        created.id,
        .finished,
        finishedAt: finishedAt,
      );

      expect(updated.readStatus, ReadStatus.finished);
      expect(updated.finishedAt, isNotNull);
      expect(
        updated.finishedAt!.isAtSameMomentAs(finishedAt.copyWith(millisecond: 0, microsecond: 0)),
        true,
      );
    });

    test('updateReadStatus - updates read chapter', () async {
      final FicsCompanion fic = .insert(
        title: 'Chapter Fic',
        author: 'Chapter Author',
        words: 5000,
        status: .ongoing,
        readStatus: .reading,
        chapters: const Value(10),
      );

      final created = await database.ficsDao.createFic(fic);
      final updated = await database.ficsDao.updateReadStatus(created.id, .reading, readChapter: 5);

      expect(updated.readChapter, 5);
    });

    test('updateReadChapter - updates only chapter', () async {
      final FicsCompanion fic = .insert(
        title: 'Chapter Update',
        author: 'Chapter Author',
        words: 3000,
        status: .ongoing,
        readStatus: .reading,
        chapters: const Value(20),
      );

      final created = await database.ficsDao.createFic(fic);
      final updated = await database.ficsDao.updateReadChapter(created.id, 15);

      expect(updated.readChapter, 15);
      expect(updated.readStatus, ReadStatus.reading);
    });

    test('updateFinishedAt - updates finish date', () async {
      final FicsCompanion fic = .insert(
        title: 'Finish Date',
        author: 'Finish Author',
        words: 1000,
        status: .complete,
        readStatus: .reading,
      );

      final created = await database.ficsDao.createFic(fic);
      final finishedAt = DateTime(2024, 1, 1);
      final updated = await database.ficsDao.updateFinishedAt(created.id, finishedAt);

      expect(updated.finishedAt, isNotNull);
      expect(updated.finishedAt!.isAtSameMomentAs(finishedAt), true);
    });

    test('updateFinishedAt - clears finish date', () async {
      final FicsCompanion fic = .insert(
        title: 'Clear Finish',
        author: 'Clear Author',
        words: 1000,
        status: .complete,
        readStatus: .finished,
        finishedAt: Value(DateTime(2024, 1, 1)),
      );

      final created = await database.ficsDao.createFic(fic);
      final updated = await database.ficsDao.updateFinishedAt(created.id, null);

      expect(updated.finishedAt, isNull);
    });
  });

  group('Database - Query Methods', () {
    setUp(() async {
      final fics = [
        FicsCompanion.insert(
          title: 'Reading Fic 1',
          author: 'Author A',
          words: 1000,
          status: .ongoing,
          readStatus: .reading,
        ),
        FicsCompanion.insert(
          title: 'Reading Fic 2',
          author: 'Author B',
          words: 2000,
          status: .ongoing,
          readStatus: .reading,
        ),
        FicsCompanion.insert(
          title: 'Finished Fic 1',
          author: 'Author A',
          words: 3000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 15)),
        ),
        FicsCompanion.insert(
          title: 'Unread Fic 1',
          author: 'Author C',
          words: 4000,
          status: .ongoing,
          readStatus: .unread,
        ),
      ];

      for (final fic in fics) {
        await database.ficsDao.createFic(fic);
      }
    });

    test('getCurrentlyReading - returns reading fics', () async {
      final reading = await database.ficsDao.getCurrentlyReading(10);

      expect(reading.length, 2);
      expect(reading.every((f) => f.readStatus == .reading), true);
    });

    test('getCurrentlyReading - respects limit', () async {
      final reading = await database.ficsDao.getCurrentlyReading(1);

      expect(reading.length, 1);
    });

    test('getRecentlyFinished - returns finished fics sorted by date', () async {
      final finished = await database.ficsDao.getRecentlyFinished(10);

      expect(finished.length, 1);
      expect(finished.first.readStatus, ReadStatus.finished);
      expect(finished.first.title, 'Finished Fic 1');
    });

    test('getLatestUnread - returns unread fics sorted by added date', () async {
      final unread = await database.ficsDao.getLatestUnread(10);

      expect(unread.length, 1);
      expect(unread.first.readStatus, ReadStatus.unread);
      expect(unread.first.title, 'Unread Fic 1');
    });

    test('getDeleted - returns deleted fics', () async {
      final readingFics = await database.ficsDao.getCurrentlyReading(2);
      await database.ficsDao.deleteFic(readingFics.first.id);
      final deleted = await database.ficsDao.getDeleted();

      expect(deleted.length, 1);
      expect(deleted.first.isDeleted, true);
    });

    test('getFicCount - returns count of non-deleted fics', () async {
      final count = await database.ficsDao.getFicCount();

      expect(count, 4);
    });

    test('getFicCount - excludes deleted fics', () async {
      final readingFics = await database.ficsDao.getCurrentlyReading(2);
      await database.ficsDao.deleteFic(readingFics.first.id);
      final count = await database.ficsDao.getFicCount();

      expect(count, 3);
    });
  });

  group('Database - Search Methods', () {
    setUp(() async {
      final fics = [
        FicsCompanion.insert(
          title: 'Harry Potter Adventure',
          author: 'JK Rowling',
          words: 100000,
          status: .complete,
          readStatus: .finished,
          rating: const Value(5),
          finishedAt: Value(DateTime(2024, 1, 10)),
          tags: Value(jsonEncode(['fantasy', 'magic', 'hogwarts'])),
        ),
        FicsCompanion.insert(
          title: 'Hermione Granger Mystery',
          author: 'JK Rowling',
          words: 80000,
          status: .ongoing,
          readStatus: .reading,
          rating: const Value(4),
          tags: Value(jsonEncode(['mystery', 'school'])),
        ),
        FicsCompanion.insert(
          title: 'Drama Without Magic',
          author: 'Another Author',
          words: 50000,
          status: .complete,
          readStatus: .unread,
          rating: const Value(3),
          tags: Value(jsonEncode(['drama', 'romance'])),
        ),
        FicsCompanion.insert(
          title: 'Deleted Fic',
          author: 'Deleted Author',
          words: 1000,
          status: .ongoing,
          readStatus: .unread,
          isDeleted: const Value(true),
        ),
      ];

      for (final fic in fics) {
        await database.ficsDao.createFic(fic);
      }
    });

    test('searchFics - returns all non-deleted fics with empty criteria', () async {
      final criteria = const SearchCriteria();
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 3);
      expect(results.every((f) => !f.isDeleted), true);
    });

    test('searchFics - filters by read status', () async {
      final criteria = SearchCriteria(readStatus: ReadStatus.reading.value);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 1);
      expect(results.first.readStatus, ReadStatus.reading);
      expect(results.first.title, 'Hermione Granger Mystery');
    });

    test('searchFics - filters by minimum rating', () async {
      final criteria = const SearchCriteria(ratingMin: 4);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 2);
      expect(results.every((f) => f.rating != null && f.rating! >= 4), true);
    });

    test('searchFics - filters by title query', () async {
      final criteria = const SearchCriteria(titleQueries: ['Harry']);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 1);
      expect(results.first.title, contains('Harry'));
    });

    test('searchFics - filters by author query', () async {
      final criteria = const SearchCriteria(authorQueries: ['JK Rowling']);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 2);
      expect(results.every((f) => f.author == 'JK Rowling'), true);
    });

    test('searchFics - filters by tag', () async {
      final criteria = const SearchCriteria(tagQueries: ['magic']);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 1);
      expect(results.first.title, 'Harry Potter Adventure');
    });

    test('searchFics - handles multiple title queries', () async {
      final criteria = const SearchCriteria(titleQueries: ['Harry', 'Hermione']);
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.length, 2);
    });

    test('searchFics - applies sorting by title ascending', () async {
      final criteria = const SearchCriteria();
      final results = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .title,
        sortDirection: 'asc',
        pageKey: 0,
        pageSize: 10,
      );

      expect(results.first.title, 'Drama Without Magic');
      expect(results.last.title, 'Hermione Granger Mystery');
    });

    test('searchFics - applies pagination', () async {
      final criteria = const SearchCriteria();
      final page1 = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 0,
        pageSize: 2,
      );

      final page2 = await database.ficsDao.searchFics(
        criteria: criteria,
        sortField: .addedAt,
        sortDirection: 'desc',
        pageKey: 2,
        pageSize: 2,
      );

      expect(page1.length, 2);
      expect(page2.length, 1);
      expect(page1, isNot(equals(page2)));
    });
  });

  group('Database - Statistics Methods', () {
    setUp(() async {
      final fics = [
        FicsCompanion.insert(
          title: 'Finished Fic 1',
          author: 'Author A',
          words: 50000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 5)),
        ),
        FicsCompanion.insert(
          title: 'Finished Fic 2',
          author: 'Author A',
          words: 30000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 15)),
        ),
        FicsCompanion.insert(
          title: 'Finished Fic 3',
          author: 'Author B',
          words: 20000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 10)),
        ),
        FicsCompanion.insert(
          title: 'Unfinished Fic',
          author: 'Author A',
          words: 10000,
          status: .ongoing,
          readStatus: .reading,
        ),
      ];

      for (final fic in fics) {
        await database.ficsDao.createFic(fic);
      }
    });

    test('getUniqueAuthorCount - counts distinct authors', () async {
      final count = await database.ficsDao.getUniqueAuthorCount();

      expect(count, 2);
    });

    test('getUniqueAuthorCount - filters by date range', () async {
      final count = await database.ficsDao.getUniqueAuthorCount(
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 1, 31),
      );

      expect(count, 1);
    });

    test('getReadCount - counts finished fics', () async {
      final count = await database.ficsDao.getReadCount();

      expect(count, 3);
    });

    test('getReadCount - filters by date range', () async {
      final count = await database.ficsDao.getReadCount(
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 1, 31),
      );

      expect(count, 2);
    });

    test('getWordsRead - sums words from finished fics', () async {
      final words = await database.ficsDao.getWordsRead();

      expect(words, 100000);
    });

    test('getWordsRead - filters by date range', () async {
      final words = await database.ficsDao.getWordsRead(
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 1, 31),
      );

      expect(words, 80000);
    });
  });

  group('Database - Source Methods', () {
    test('getFicForSource - returns fic with matching source', () async {
      final FicsCompanion fic = .insert(
        title: 'Source Fic',
        author: 'Source Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
        source: const Value('https://example.com/fic/123'),
      );

      await database.ficsDao.createFic(fic);
      final retrieved = await database.ficsDao.getFicForSource('https://example.com/fic/123');

      expect(retrieved, isNotNull);
      expect(retrieved!.title, 'Source Fic');
      expect(retrieved.source, 'https://example.com/fic/123');
    });

    test('getFicForSource - returns null for non-existent source', () async {
      final FicsCompanion fic = .insert(
        title: 'No Source',
        author: 'No Source Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
      );

      await database.ficsDao.createFic(fic);
      final retrieved = await database.ficsDao.getFicForSource('https://example.com/fic/999');

      expect(retrieved, isNull);
    });

    test('getFicForSource - ignores deleted fics', () async {
      final FicsCompanion fic = .insert(
        title: 'Deleted Source',
        author: 'Deleted Author',
        words: 1000,
        status: .ongoing,
        readStatus: .unread,
        source: const Value('https://example.com/fic/456'),
      );

      final created = await database.ficsDao.createFic(fic);
      await database.ficsDao.deleteFic(created.id);
      final retrieved = await database.ficsDao.getFicForSource('https://example.com/fic/456');

      expect(retrieved, isNull);
    });
  });

  group('Database - Batch Operations', () {
    test('restoreAllDeleted - restores all soft-deleted fics', () async {
      final fics = [
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author 1',
          words: 1000,
          status: .ongoing,
          readStatus: .unread,
        ),
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author 2',
          words: 2000,
          status: .ongoing,
          readStatus: .unread,
        ),
      ];

      final ids = <String>[];
      for (final fic in fics) {
        final created = await database.ficsDao.createFic(fic);
        ids.add(created.id);
      }

      for (final id in ids) {
        await database.ficsDao.deleteFic(id);
      }

      final restored = await database.ficsDao.restoreAllDeleted();
      expect(restored.length, 2);
      expect(restored.every((f) => !f.isDeleted), true);
    });

    test('permanentlyDeleteAllDeleted - removes all soft-deleted fics', () async {
      final fics = [
        FicsCompanion.insert(
          title: 'Keep This',
          author: 'Keep Author',
          words: 1000,
          status: .ongoing,
          readStatus: .unread,
        ),
        FicsCompanion.insert(
          title: 'Delete This',
          author: 'Delete Author',
          words: 2000,
          status: .ongoing,
          readStatus: .unread,
        ),
      ];

      final keepId = (await database.ficsDao.createFic(fics[0])).id;
      final deleteId = (await database.ficsDao.createFic(fics[1])).id;

      await database.ficsDao.deleteFic(deleteId);
      final deleted = await database.ficsDao.permanentlyDeleteAllDeleted();

      expect(deleted.length, 1);
      expect(deleted.first.id, deleteId);

      final remaining = await database.ficsDao.getFic(keepId);
      expect(remaining.id, keepId);
    });
  });

  group('Database - Import/Export', () {
    test('exportFics - exports all fics without IDs', () async {
      final fics = [
        FicsCompanion.insert(
          title: 'Export Fic 1',
          author: 'Export Author 1',
          words: 1000,
          status: .ongoing,
          readStatus: .unread,
          tags: Value(jsonEncode(['tag1', 'tag2'])),
        ),
        FicsCompanion.insert(
          title: 'Export Fic 2',
          author: 'Export Author 2',
          words: 2000,
          status: .complete,
          readStatus: .finished,
        ),
      ];

      for (final fic in fics) {
        await database.ficsDao.createFic(fic);
      }

      final exported = await database.ficsDao.exportFics();

      expect(exported.length, 2);
      expect(exported.every((map) => !map.containsKey('id')), true);
      expect(exported.first['title'], 'Export Fic 1');
    });

    test('importFics - imports fics with new IDs', () async {
      final importData = [
        {
          'title': 'Import Fic 1',
          'author': 'Import Author 1',
          'words': 1000,
          'status': 'ongoing',
          'read_status': 'unread',
          'tags': ['action', 'adventure'],
          'is_deleted': false,
        },
        {
          'title': 'Import Fic 2',
          'author': 'Import Author 2',
          'words': 2000,
          'status': 'complete',
          'read_status': 'finished',
          'tags': ['drama'],
          'is_deleted': 0,
        },
      ];

      await database.ficsDao.importFics(importData);

      final allFics = await database.select(database.fics).get();
      expect(allFics.length, 2);
      expect(allFics.every((f) => f.id.isNotEmpty), true);
      expect(allFics.first.title, 'Import Fic 1');
      expect(allFics.last.title, 'Import Fic 2');
    });

    test('importFics - handles numeric is_deleted values', () async {
      final importData = [
        {
          'title': 'Not Deleted',
          'author': 'Author',
          'words': 1000,
          'status': 'ongoing',
          'read_status': 'unread',
          'is_deleted': 0,
        },
        {
          'title': 'Deleted',
          'author': 'Author',
          'words': 2000,
          'status': 'ongoing',
          'read_status': 'unread',
          'is_deleted': 1,
        },
      ];

      await database.ficsDao.importFics(importData);

      final allFics = await database.select(database.fics).get();
      expect(allFics.where((f) => f.title == 'Not Deleted').first.isDeleted, false);
      expect(allFics.where((f) => f.title == 'Deleted').first.isDeleted, true);
    });

    test('importFics - handles insertOrReplace mode', () async {
      final importData = [
        {
          'title': 'Replace Me',
          'author': 'Replace Author',
          'words': 1000,
          'status': 'ongoing',
          'read_status': 'unread',
          'is_deleted': false,
        },
      ];

      await database.ficsDao.importFics(importData);
      await database.ficsDao.importFics(importData);

      final allFics = await database.select(database.fics).get();
      expect(allFics.length, 2);
    });
  });
}
