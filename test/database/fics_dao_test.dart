import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;
  late FicsDao dao;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.ficsDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('FicsDao - createFic', () {
    test('creates fic with all required fields', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test Fic',
          author: 'Test Author',
          words: 5000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      expect(fic.id.isNotEmpty, true);
      expect(fic.title, 'Test Fic');
      expect(fic.author, 'Test Author');
      expect(fic.words, 5000);
      expect(fic.isDeleted, false);
      expect(fic.addedAt, isNotNull);
      expect(fic.modifiedAt, isNotNull);
    });

    test('generates UUID for id', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .ongoing,
          readStatus: .reading,
        ),
      );

      expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$').hasMatch(fic.id),
        true,
      );
    });

    test('sets default values for addedAt, modifiedAt, isDeleted', () async {
      final beforeCreate = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      final afterCreate = DateTime.now().toUtc().add(const Duration(seconds: 1));

      expect(fic.addedAt.isAfter(beforeCreate), true);
      expect(fic.addedAt.isBefore(afterCreate), true);
      expect(fic.modifiedAt.isAfter(beforeCreate), true);
      expect(fic.modifiedAt.isBefore(afterCreate), true);
      expect(fic.isDeleted, false);
    });
  });

  group('FicsDao - searchFics', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Harry Potter Adventure',
          author: 'JK Rowling',
          words: 100000,
          status: .complete,
          readStatus: .unread,
          rating: const Value(5),
          addedAt: Value(DateTime(2024, 1, 15)),
          tags: const Value('["harry", "potter", "adventure"]'),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Star Wars Journey',
          author: 'George Lucas',
          words: 75000,
          status: .ongoing,
          readStatus: .reading,
          rating: const Value(4),
          addedAt: Value(DateTime(2024, 2, 20)),
          tags: const Value('["star", "wars", "space"]'),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Dragon Tale',
          author: 'JK Rowling',
          words: 50000,
          status: .complete,
          readStatus: .finished,
          rating: const Value(3),
          finishedAt: Value(DateTime(2024, 3, 1)),
          addedAt: Value(DateTime(2024, 1, 1)),
          tags: const Value('["dragon", "fantasy"]'),
        ),
      );
    });

    test('returns all non-deleted fics with empty criteria', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 3);
      expect(results.every((f) => !f.isDeleted), true);
    });

    test('filters by text query in title', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(query: 'Harry'),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 1);
      expect(results.first.title.contains('Harry'), true);
    });

    test('filters by readStatus', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(readStatus: 'reading'),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 1);
      expect(results.first.readStatus, ReadStatus.reading);
    });

    test('filters by minimum rating', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(ratingMin: 4),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 2);
      expect(results.every((f) => f.rating != null && f.rating! >= 4), true);
    });

    test('applies pagination', () async {
      final page1 = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 2,
          )
          .get();

      expect(page1.length, 2);
    });

    test('sorts ascending by title', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'title',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.first.title, 'Dragon Tale');
      expect(results.last.title, 'Star Wars Journey');
    });

    test('filters by shelfId', () async {
      final shelf = await db.shelvesDao.createShelf(const ShelfCompanion(name: Value('Favorites')));
      final fics = await dao.select(dao.fics).get();
      final targetFic = fics.first;

      await db.shelvesDao.assignFicToShelf(targetFic.id, shelf.id);

      final results = await dao
          .searchFics(
            criteria: SearchCriteria(shelfId: shelf.id),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 1);
      expect(results.first.id, targetFic.id);
    });
  });

  group('FicsDao - getFic', () {
    test('returns fic when id exists', () async {
      final created = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final result = await dao.queryFic(created.id).get();

      expect(result.isNotEmpty, true);
      expect(result.first.id, created.id);
    });

    test('returns empty when id does not exist', () async {
      final result = await dao.queryFic('non-existent-id').get();

      expect(result.isEmpty, true);
    });
  });

  group('FicsDao - getCurrentlyReading', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Reading 1',
          author: 'Author',
          words: 1000,
          status: .ongoing,
          readStatus: .reading,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Reading 2',
          author: 'Author',
          words: 2000,
          status: .ongoing,
          readStatus: .reading,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Unread',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
    });

    test('returns only reading status fics', () async {
      final results = await dao.queryCurrentlyReading(10).get();

      expect(results.length, 2);
      expect(results.every((f) => f.readStatus == .reading), true);
    });

    test('respects limit parameter', () async {
      final results = await dao.queryCurrentlyReading(1).get();

      expect(results.length, 1);
    });

    test('returns empty when no reading fics', () async {
      final results = await dao.queryCurrentlyReading(0).get();

      expect(results.length, 0);
    });
  });

  group('FicsDao - getRecentlyFinished', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Finished Recent',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 15)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Finished Old',
          author: 'Author',
          words: 2000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 10)),
        ),
      );
    });

    test('returns only finished status fics', () async {
      final results = await dao.queryRecentlyFinished(10).get();

      expect(results.length, 2);
      expect(results.every((f) => f.readStatus == .finished), true);
    });

    test('orders by finishedAt descending', () async {
      final results = await dao.queryRecentlyFinished(10).get();

      expect(results.first.title, 'Finished Recent');
      expect(results.last.title, 'Finished Old');
    });
  });

  group('FicsDao - getLatestUnread', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Unread Oldest',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
          addedAt: Value(DateTime(2024, 1, 1)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Unread Newest',
          author: 'Author',
          words: 2000,
          status: .complete,
          readStatus: .unread,
          addedAt: Value(DateTime(2024, 3, 15)),
        ),
      );
    });

    test('returns only unread status fics', () async {
      final results = await dao.queryLatestUnread(10).get();

      expect(results.length, 2);
      expect(results.every((f) => f.readStatus == .unread), true);
    });

    test('orders by addedAt descending', () async {
      final results = await dao.queryLatestUnread(10).get();

      expect(results.first.title, 'Unread Newest');
      expect(results.last.title, 'Unread Oldest');
    });
  });

  group('FicsDao - getDeleted', () {
    test('returns only soft-deleted fics', () async {
      final fic1 = await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.deleteFic(fic1.id);

      final results = await dao.queryDeleted().get();

      expect(results.length, 1);
      expect(results.first.id, fic1.id);
      expect(results.first.isDeleted, true);
    });

    test('returns empty when no deleted fics', () async {
      final results = await dao.queryDeleted().get();

      expect(results.length, 0);
    });
  });

  group('FicsDao - getUniqueAuthorCount', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author A',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 15)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author A',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 20)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 3',
          author: 'Author B',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 10)),
        ),
      );
    });

    test('counts unique authors for all finished fics (no date filter)', () async {
      final count = await dao.queryUniqueAuthorCount().getSingle();

      expect(count, 2);
    });

    test('filters by startDate only', () async {
      final count = await dao.queryUniqueAuthorCount(startDate: DateTime(2024, 2, 1)).getSingle();

      expect(count, 2);
    });

    test('filters by both startDate and endDate', () async {
      final count = await dao
          .queryUniqueAuthorCount(startDate: DateTime(2024, 2, 15), endDate: DateTime(2024, 2, 19))
          .getSingle();

      expect(count, 1);
    });

    test('returns 0 when no matching fics', () async {
      final count = await dao
          .queryUniqueAuthorCount(startDate: DateTime(2025, 1, 1), endDate: DateTime(2025, 12, 31))
          .getSingle();

      expect(count, 0);
    });
  });

  group('FicsDao - getReadCount', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 15)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 20)),
        ),
      );
    });

    test('counts all finished fics (no date filter)', () async {
      final count = await dao.queryReadCount().getSingle();

      expect(count, 2);
    });

    test('filters by startDate', () async {
      final count = await dao.queryReadCount(startDate: DateTime(2024, 3, 1)).getSingle();

      expect(count, 1);
    });
  });

  group('FicsDao - getWordsRead', () {
    setUp(() async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 10000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 15)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author',
          words: 25000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 20)),
        ),
      );
    });

    test('sums words for all finished fics', () async {
      final count = await dao.queryWordsRead().getSingle();

      expect(count, 35000);
    });

    test('filters by date range', () async {
      final count = await dao.queryWordsRead(startDate: DateTime(2024, 3, 1)).getSingle();

      expect(count, 25000);
    });
  });

  group('FicsDao - getFicCount', () {
    test('returns count of all non-deleted fics', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .reading,
        ),
      );

      final count = await dao.queryFicCount().getSingle();

      expect(count, 2);
    });

    test('returns 0 when database is empty', () async {
      final count = await dao.queryFicCount().getSingle();

      expect(count, 0);
    });
  });

  group('FicsDao - getFicForSource', () {
    test('returns fic when source exists', () async {
      const source = 'https://example.com/fic';
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
          source: const Value(source),
        ),
      );

      final result = await dao.queryFicForSource(source).get();

      expect(result.isNotEmpty, true);
      expect(result.first!.source, source);
    });

    test('returns empty when source does not exist', () async {
      final result = await dao.queryFicForSource('https://nonexistent.com/fic').get();

      expect(result.isEmpty, true);
    });
  });

  group('FicsDao - updateFic', () {
    test('updates specified fields', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Original Title',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final updated = await dao.updateFic(
        FicsCompanion(
          id: Value(fic.id),
          title: const Value('Updated Title'),
          words: const Value(2000),
        ),
      );

      expect(updated!.title, 'Updated Title');
      expect(updated.words, 2000);
      expect(updated.author, 'Author');
    });
  });

  group('FicsDao - updateRating', () {
    test('updates rating to valid value', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final updated = await dao.updateRating(fic.id, 5);

      expect(updated!.rating, 5);
    });

    test('sets rating to null', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
          rating: const Value(5),
        ),
      );

      final updated = await dao.updateRating(fic.id, null);

      expect(updated!.rating, null);
    });
  });

  group('FicsDao - updateReadStatus', () {
    test('updates to reading status', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final updated = await dao.updateReadStatus(fic.id, .reading);

      expect(updated!.readStatus, ReadStatus.reading);
    });

    test('updates to finished status with finishedAt', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .reading,
        ),
      );
      final finishedAt = DateTime(2024, 3, 15);

      final updated = await dao.updateReadStatus(fic.id, .finished, finishedAt: finishedAt);

      expect(updated!.readStatus, ReadStatus.finished);
      expect(updated.finishedAt, finishedAt);
    });
  });

  group('FicsDao - updateReadChapter', () {
    test('updates readChapter to positive value', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .ongoing,
          readStatus: .reading,
          chapters: const Value(10),
        ),
      );

      final updated = await dao.updateReadChapter(fic.id, 5);

      expect(updated!.readChapter, 5);
    });
  });

  group('FicsDao - updateFinishedAt', () {
    test('sets finishedAt to valid datetime', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .reading,
        ),
      );
      final finishedAt = DateTime(2024, 3, 15, 10, 30);

      final updated = await dao.updateFinishedAt(fic.id, finishedAt);

      expect(updated!.finishedAt, finishedAt);
    });

    test('sets finishedAt to null', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 1)),
        ),
      );

      final updated = await dao.updateFinishedAt(fic.id, null);

      expect(updated!.finishedAt, null);
    });
  });

  group('FicsDao - watchMilestoneStats', () {
    test('counts finished fics on weekends', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Saturday Fic',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 9)),
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Weekday Fic',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 11)),
        ),
      );

      final stats = await dao.queryMilestoneStats().getSingle();

      expect(stats.finishedOnWeekend, 1);
    });
  });

  group('FicsDao - deleteFic', () {
    test('soft-deletes fic', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final deleted = await dao.deleteFic(fic.id);

      expect(deleted!.isDeleted, true);
    });
  });

  group('FicsDao - permanentlyDeleteFic', () {
    test('permanently removes fic from database', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      await dao.permanentlyDeleteFic(fic.id);

      final result = await dao.queryFic(fic.id).get();
      expect(result.isEmpty, true);
    });
  });

  group('FicsDao - permanentlyDeleteAllDeleted', () {
    test('deletes all soft-deleted fics', () async {
      final fic1 = await dao.createFic(
        FicsCompanion.insert(
          title: 'Deleted 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Not Deleted',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.deleteFic(fic1.id);

      final deleted = await dao.permanentlyDeleteAllDeleted();

      expect(deleted.length, 1);
    });
  });

  group('FicsDao - restoreFic', () {
    test('restores soft-deleted fic', () async {
      final fic = await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.deleteFic(fic.id);

      final restored = await dao.restoreFic(fic.id);

      expect(restored!.isDeleted, false);
    });
  });

  group('FicsDao - restoreAllDeleted', () {
    test('restores all soft-deleted fics', () async {
      final fic1 = await dao.createFic(
        FicsCompanion.insert(
          title: 'Deleted 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.deleteFic(fic1.id);

      final restored = await dao.restoreAllDeleted();

      expect(restored.length, 1);
      expect(restored.every((f) => !f.isDeleted), true);
    });
  });

  group('FicsDao - importFics', () {
    test('imports single fic', () async {
      final json = [
        {
          'title': 'imported Fic',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'tags': ['tag1', 'tag2'],
        },
      ];

      await dao.importFics(json);

      final fics = await dao.select(dao.fics).get();
      expect(fics.length, 1);
      expect(fics.first.title, 'imported Fic');
    });

    test('imports multiple fics', () async {
      final json = [
        {
          'title': 'Fic 1',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
        },
        {
          'title': 'Fic 2',
          'author': 'Author',
          'words': 2000,
          'status': 'ongoing',
          'read_status': 'reading',
        },
      ];

      await dao.importFics(json);

      final fics = await dao.select(dao.fics).get();
      expect(fics.length, 2);
    });

    test('converts tags list to JSON string', () async {
      final json = [
        {
          'title': 'Fic',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'tags': ['harry', 'potter', 'adventure'],
        },
      ];

      await dao.importFics(json);

      final fics = await dao.select(dao.fics).get();
      expect(fics.first.tags, '["harry","potter","adventure"]');
    });

    test('handles is_deleted as 0/1 integer', () async {
      final json = [
        {
          'title': 'Not Deleted',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'is_deleted': 0,
        },
        {
          'title': 'Deleted',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'is_deleted': 1,
        },
      ];

      await dao.importFics(json);

      final fics = await dao.select(dao.fics).get();
      expect(fics.where((f) => !f.isDeleted).length, 1);
      expect(fics.where((f) => f.isDeleted).length, 1);
    });

    test('handles is_deleted as boolean', () async {
      final json = [
        {
          'title': 'Deleted',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'is_deleted': true,
        },
      ];

      await dao.importFics(json);

      final fics = await dao.select(dao.fics).get();
      expect(fics.first.isDeleted, true);
    });

    test('edge: empty list', () async {
      await dao.importFics([]);

      final fics = await dao.select(dao.fics).get();
      expect(fics, isEmpty);
    });
  });

  group('FicsDao - exportFics', () {
    test('exports all fics', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 2',
          author: 'Author',
          words: 2000,
          status: .ongoing,
          readStatus: .reading,
        ),
      );

      final exported = await dao.exportFics();

      expect(exported.length, 2);
    });

    test('excludes id field from export', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      final exported = await dao.exportFics();

      expect(exported.first.containsKey('id'), false);
    });

    test('includes all other fields', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Test',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
          rating: const Value(5),
        ),
      );

      final exported = await dao.exportFics();

      expect(exported.first['title'], 'Test');
      expect(exported.first['author'], 'Author');
      expect(exported.first['words'], 1000);
      expect(exported.first['rating'], 5);
    });

    test('returns empty list when database is empty', () async {
      final exported = await dao.exportFics();

      expect(exported, isEmpty);
    });
  });

  group('FicsDao - deleteAllFics', () {
    test('deletes all fics from database', () async {
      await dao.createFic(
        FicsCompanion.insert(
          title: 'Fic 1',
          author: 'Author',
          words: 1000,
          status: .complete,
          readStatus: .unread,
        ),
      );

      await dao.deleteAllFics();

      final fics = await dao.select(dao.fics).get();
      expect(fics, isEmpty);
    });
  });

  group('FicsDao - triggerRefresh', () {
    test('triggers table update notification', () async {
      var notified = false;
      final subscription = dao.db
          .tableUpdates()
          .where(
            (updates) =>
                updates.any((update) => update == TableUpdate.onTable(dao.fics, kind: .update)),
          )
          .listen((_) {
            notified = true;
          });

      dao.triggerRefresh();

      await Future.delayed(const Duration(milliseconds: 100));
      await subscription.cancel();

      expect(notified, true);
    });
  });
}
