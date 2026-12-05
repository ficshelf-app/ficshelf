import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/model/search_criteria.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_stats_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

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

  group('FicsDao search and pagination', () {
    test('filters by query, shelf, ranges, sorting, pagination, and excludes deleted', () async {
      final favorites = await db.shelvesDao.createShelf(
        createTestShelfCompanion(name: 'Favorites'),
      );

      final alpha = await dao.createFic(
        createTestFicsCompanion(
          title: 'Alpha Quest',
          author: 'Alice',
          words: 1500,
          rating: const Value(5),
          tags: '["hero","quest"]',
          addedAt: .utc(2024, 1, 10),
          source: const Value('https://archiveofourown.org/works/1'),
        ),
      );
      await db.shelvesDao.assignFicToShelf(alpha.id, favorites.id);

      await dao.createFic(
        createTestFicsCompanion(
          title: 'Beta Story',
          author: 'Bob',
          words: 2500,
          rating: const Value(4),
          tags: '["space"]',
          addedAt: .utc(2024, 1, 12),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Gamma Tale',
          author: 'Cara',
          words: 3500,
          rating: const Value(5),
          tags: '["quest"]',
          addedAt: .utc(2024, 1, 14),
          isDeleted: true,
        ),
      );

      final filtered = await dao
          .searchFics(
            criteria: SearchCriteria(
              query: 'quest',
              shelfId: favorites.id,
              ratingMin: 5,
              startDate: .utc(2024),
              endDate: .utc(2024, 1, 31),
              wordsMin: 1000,
              wordsMax: 2000,
            ),
            sortField: 'title',
            sortDirection: 'asc',
            pageKey: 1,
            pageSize: 10,
          )
          .get();

      expect(filtered.map((fic) => fic.id), [alpha.id]);

      final paged = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 2,
            pageSize: 1,
          )
          .get();

      expect(paged, hasLength(1));
      expect(paged.single.title, 'Beta Story');
    });

    test('finds a fic by one of its pairings', () async {
      final paired = await dao.createFic(
        createTestFicsCompanion(title: 'Paired', pairings: '["Harry P./Hermione G."]'),
      );
      await dao.createFic(createTestFicsCompanion(title: 'Unpaired'));

      final found = await dao
          .searchFics(
            criteria: const SearchCriteria(query: 'Harry P./Hermione G.'),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 1,
            pageSize: 10,
          )
          .get();

      expect(found.map((fic) => fic.id), [paired.id]);
    });

    test('finds fics by fandom and by character', () async {
      final byFandom = await dao.createFic(createTestFicsCompanion(fandoms: '["Naruto"]'));
      final byCharacter = await dao.createFic(createTestFicsCompanion(characters: '["Sakura H."]'));
      await dao.createFic(createTestFicsCompanion(title: 'Neither'));

      Future<List<String>> search(String query) => dao
          .searchFics(
            criteria: SearchCriteria(query: query),
            sortField: 'added_at',
            sortDirection: 'asc',
            pageKey: 1,
            pageSize: 10,
          )
          .map((fic) => fic.id)
          .get();

      expect(await search('Naruto'), [byFandom.id]);
      expect(await search('Sakura'), [byCharacter.id]);
    });
  });

  group('FicsDao sort fallback', () {
    test('unknown sort field and direction fall back to newest first', () async {
      final older = await dao.createFic(createTestFicsCompanion(addedAt: .utc(2024)));
      final newer = await dao.createFic(createTestFicsCompanion(addedAt: .utc(2024, 2)));

      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'foo',
            sortDirection: 'bar',
            pageKey: 1,
            pageSize: 10,
          )
          .get();

      expect(results.map((fic) => fic.id), [newer.id, older.id]);
    });

    test('ties are broken by id so paging is stable', () async {
      for (final id in ['b', 'a', 'c']) {
        await dao.createFic(createTestFicsCompanion(id: id, words: 100));
      }

      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(),
            sortField: 'words',
            sortDirection: 'asc',
            pageKey: 1,
            pageSize: 10,
          )
          .get();

      expect(results.map((fic) => fic.id), ['a', 'b', 'c']);
    });
  });

  group('FicsDao shelf filter', () {
    test('excludes fics removed from the shelf and returns them once re-assigned', () async {
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion(name: 'Filtered'));
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Moves Around'));

      Future<List<Fic>> filterByShelf() => dao
          .searchFics(
            criteria: SearchCriteria(shelfId: shelf.id),
            sortField: 'title',
            sortDirection: 'asc',
            pageKey: 1,
            pageSize: 10,
          )
          .get();

      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await db.shelvesDao.removeFicFromShelf(fic.id, shelf.id);
      expect(await filterByShelf(), isEmpty);

      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      expect((await filterByShelf()).map((f) => f.id), [fic.id]);
    });
  });

  group('FicsDao mutations', () {
    test('updates rating, read state, soft delete, restore, and hard delete', () async {
      final fic = await dao.createFic(
        createTestFicsCompanion(title: 'Mutable Fic', readStatus: .unread),
      );

      final rated = await dao.updateRating(fic.id, 7);
      expect(rated?.rating, 7);

      final reading = await dao.updateReadStatus(fic.id, .reading, readChapter: 3);
      expect(reading?.readStatus, ReadStatus.reading);
      expect(reading?.readChapter, 3);

      final deleted = await dao.deleteFic(fic.id);
      expect(deleted?.isDeleted, true);

      final restored = await dao.restoreFic(fic.id);
      expect(restored?.isDeleted, false);

      final removed = await dao.permanentlyDeleteFic(fic.id);
      expect(removed?.id, fic.id);
      expect(await dao.queryFic(fic.id).getSingleOrNull(), equals(null));
    });

    test('bulk restore and delete operate on deleted rows only', () async {
      final deletedA = await dao.createFic(createTestFicsCompanion(title: 'Deleted A'));
      final deletedB = await dao.createFic(createTestFicsCompanion(title: 'Deleted B'));
      await dao.createFic(createTestFicsCompanion(title: 'Active'));

      await dao.deleteFic(deletedA.id);
      await dao.deleteFic(deletedB.id);

      final restored = await dao.restoreAllDeleted();
      expect(restored, hasLength(2));
      expect(restored.every((fic) => !fic.isDeleted), true);

      await dao.deleteFic(deletedA.id);
      await dao.deleteFic(deletedB.id);

      final purged = await dao.permanentlyDeleteAllDeleted();
      expect(purged, hasLength(2));
      expect(await dao.queryDeleted().get(), isEmpty);
    });
  });

  group('FicsDao refresh state cleanup', () {
    Future<void> seedRefreshState(String ficId) => db.refreshDao.recordCheck(
      ficId,
      checkedAt: DateTime.utc(2024),
      nextCheckAt: DateTime.utc(2024, 1, 2),
      consecutiveFailures: 0,
      unseenUpdate: .newChapters,
    );

    Future<Set<String>> refreshStateFicIds() async => {
      for (final state in await db.select(db.ficRefreshStates).get()) state.ficId,
    };

    test('permanentlyDeleteFic removes the refresh state, soft delete keeps it', () async {
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Ongoing'));
      await seedRefreshState(fic.id);

      await dao.deleteFic(fic.id);
      expect(await refreshStateFicIds(), {fic.id});

      await dao.permanentlyDeleteFic(fic.id);
      expect(await refreshStateFicIds(), isEmpty);
    });

    test('permanentlyDeleteAllDeleted removes refresh state of deleted fics only', () async {
      final trashed = await dao.createFic(createTestFicsCompanion(title: 'Trashed'));
      final live = await dao.createFic(createTestFicsCompanion(title: 'Live'));
      await seedRefreshState(trashed.id);
      await seedRefreshState(live.id);
      await dao.deleteFic(trashed.id);

      await dao.permanentlyDeleteAllDeleted();

      expect(await refreshStateFicIds(), {live.id});
    });

    test('deleteAllFics removes every refresh state', () async {
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Ongoing'));
      await seedRefreshState(fic.id);

      await dao.deleteAllFics();

      expect(await refreshStateFicIds(), isEmpty);
    });
  });

  group('FicsDao saveFic', () {
    test('creates the fic and assigns its shelves', () async {
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion());

      final saved = await dao.saveFic(createTestFicsCompanion(title: 'New'), [shelf.id]);

      expect((await dao.queryFic(saved.id).getSingle()).title, 'New');
      final shelves = await db.shelvesDao.queryShelvesForFic(saved.id).get();
      expect(shelves.map((s) => s.id), [shelf.id]);
    });

    test('updates the fic and applies the shelf diff', () async {
      final keep = await db.shelvesDao.createShelf(createTestShelfCompanion(name: 'Keep'));
      final drop = await db.shelvesDao.createShelf(createTestShelfCompanion(name: 'Drop'));
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Old'));
      await db.shelvesDao.setFicShelves(fic.id, [keep.id, drop.id]);

      await dao.saveFic(createTestFicsCompanion(id: fic.id, title: 'Renamed'), [keep.id]);

      expect((await dao.queryFic(fic.id).getSingle()).title, 'Renamed');
      final shelves = await db.shelvesDao.queryShelvesForFic(fic.id).get();
      expect(shelves.map((s) => s.id), [keep.id]);
    });

    test('throws for a missing fic and writes no shelf rows', () async {
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion());

      await expectLater(
        dao.saveFic(createTestFicsCompanion(id: 'missing'), [shelf.id]),
        throwsStateError,
      );

      expect(await db.select(db.ficShelves).get(), isEmpty);
    });
  });

  group('FicsDao purge tombstones', () {
    Future<Set<String>> purgedIds() async => {
      for (final purged in await db.select(db.purgedFics).get()) purged.ficId,
    };

    test('permanentlyDeleteFic records a tombstone and drops assignments', () async {
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Gone'));
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion());
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      await dao.permanentlyDeleteFic(fic.id);

      expect(await purgedIds(), {fic.id});
      expect(await db.shelvesDao.getAllFicShelvesForSync(), isEmpty);
      expect(await dao.queryDeleted().get(), isEmpty);
    });

    test('permanentlyDeleteAllDeleted records tombstones for trashed fics only', () async {
      final trashed = await dao.createFic(createTestFicsCompanion(title: 'Trashed'));
      await dao.createFic(createTestFicsCompanion(title: 'Live'));
      await dao.deleteFic(trashed.id);

      await dao.permanentlyDeleteAllDeleted();

      expect(await purgedIds(), {trashed.id});
    });

    test('deleteAllFics records a tombstone for every fic', () async {
      final live = await dao.createFic(createTestFicsCompanion(title: 'Live'));
      final trashed = await dao.createFic(createTestFicsCompanion(title: 'Trashed'));
      await dao.deleteFic(trashed.id);

      await dao.deleteAllFics();

      expect(await purgedIds(), {live.id, trashed.id});
    });

    test('clearAllData clears tombstones', () async {
      final fic = await dao.createFic(createTestFicsCompanion(title: 'Gone'));
      await dao.permanentlyDeleteFic(fic.id);

      await db.clearAllData();

      expect(await purgedIds(), isEmpty);
    });
  });

  group('FicsDao import/export', () {
    test('gives an imported fic a new id when its id was purged', () async {
      const purgedId = '3f1c5a52-6b0b-4f0b-9d55-0d3d0c3a9b11';
      final fic = await dao.createFic(createTestFicsCompanion(id: purgedId, title: 'Gone'));
      await dao.permanentlyDeleteFic(fic.id);

      await dao.importFics([
        {
          'id': purgedId,
          'title': 'Back Again',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
        },
      ]);

      final imported = await dao.select(dao.fics).getSingle();
      expect(imported.title, 'Back Again');
      expect(imported.id, isNot(purgedId));
    });

    test('normalizes imported ids, tags, and is_deleted values; export omits id', () async {
      await dao.importFics([
        {
          'id': 'not-a-uuid',
          'title': 'Imported',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'tags': ['one', 'two'],
          'is_deleted': 1,
        },
      ]);

      final imported = await dao.select(dao.fics).getSingle();
      expect(imported.id, isNot('not-a-uuid'));
      expect(imported.tags, '["one","two"]');
      expect(imported.isDeleted, true);
    });
  });

  group('FicsDao aggregates and signals', () {
    test('date-bounded aggregate stats include only finished non-deleted fics in range', () async {
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Finished In Range A',
          author: 'Author A',
          words: 1000,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 10)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Finished In Range B',
          author: 'Author B',
          words: 2000,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 20)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Finished Before Range',
          author: 'Author C',
          words: 3000,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 2, 28)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Finished After Range',
          author: 'Author D',
          words: 4000,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 4)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Reading In Range',
          author: 'Author E',
          words: 5000,
          readStatus: .reading,
          finishedAt: Value(DateTime(2024, 3, 15)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Deleted Finished In Range',
          author: 'Author F',
          words: 6000,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 18)),
          isDeleted: true,
        ),
      );

      final start = DateTime(2024, 3);
      final end = DateTime(2024, 3, 31, 23, 59, 59);

      final readCount = await dao.queryReadCount(startDate: start, endDate: end).getSingle();
      final uniqueAuthors = await dao
          .queryUniqueAuthorCount(startDate: start, endDate: end)
          .getSingle();
      final wordsRead = await dao.queryWordsRead(startDate: start, endDate: end).getSingle();

      expect(readCount, 2);
      expect(uniqueAuthors, 2);
      expect(wordsRead, 3000);
    });

    test('aggregate stats respect one-sided date bounds', () async {
      await dao.createFic(
        createTestFicsCompanion(
          title: 'January Finish',
          author: 'Author A',
          words: 1500,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 1, 15)),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'March Finish',
          author: 'Author B',
          words: 2500,
          readStatus: .finished,
          finishedAt: Value(DateTime(2024, 3, 15)),
        ),
      );

      final fromMarch = await dao.queryReadCount(startDate: DateTime(2024, 3)).getSingle();
      final untilJanuary = await dao
          .queryWordsRead(endDate: DateTime(2024, 1, 31, 23, 59, 59))
          .getSingle();

      expect(fromMarch, 1);
      expect(untilJanuary, 1500);
    });

    test('reports word cloud, random unread, and milestone stats', () async {
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Unread One',
          author: 'Author A',
          words: 3000,
          tags: '["tag-a","tag-b"]',
          readStatus: .unread,
          addedAt: DateTime(2024, 1, 1, 8),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Finished Same Day',
          author: 'Author A',
          words: 120000,
          chapters: const Value(60),
          rating: const Value(10),
          review: const Value('Great'),
          tags: '["tag-a"]',
          readStatus: .finished,
          addedAt: DateTime(2024, 1, 1, 1),
          finishedAt: Value(DateTime(2024, 1, 1, 2)),
          source: const Value('https://archiveofourown.org/works/2'),
        ),
      );
      await dao.createFic(
        createTestFicsCompanion(
          title: 'Weekend FFN',
          author: 'Author B',
          words: 4000,
          tags: '["tag-c"]',
          readStatus: .finished,
          addedAt: DateTime(2024, 2, 10, 10),
          finishedAt: Value(DateTime(2024, 2, 10, 6)),
          source: const Value('https://fanfiction.net/s/123'),
        ),
      );
      final statsShelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(name: 'Stats Shelf'),
      );

      final wordCloud = await dao.getTagWordCloud();
      expect(wordCloud['tag-a'], 2);
      expect(wordCloud['tag-b'], 1);

      final randomUnread = await dao.getRandomUnread();
      expect(randomUnread?.title, 'Unread One');

      final stats = await dao.queryMilestoneStats().getSingle();
      expect(stats[MilestoneMetric.totalFicCount], 3);
      expect(stats[MilestoneMetric.finishedCount], 2);
      expect(stats[MilestoneMetric.totalWordsRead], 124000);
      expect(stats[MilestoneMetric.finishedPlatformCount], 2);
      expect(stats[MilestoneMetric.topRatedCount], 1);
      expect(stats[MilestoneMetric.finishedSameDay], 2);
      expect(stats[const MilestoneMetric.finishedAtHour(0, 3)], 1);
      expect(stats[const MilestoneMetric.finishedAtHour(5, 7)], 1);
      expect(stats[MilestoneMetric.finishedOnWeekend], 1);
      expect(stats[MilestoneMetric.shelfCount], 1);

      final unlocked = kAllMilestones.where((m) => m.isUnlocked(stats)).map((m) => m.id);
      expect(
        unlocked.toSet(),
        equals({
          'chapters_50',
          'early_bird',
          'epic_100k',
          'epic_in_a_day',
          'fics_1',
          'first_rating',
          'first_review',
          'new_years_reader',
          'night_owl',
          'perfect_10',
          'platform_crosser',
          'short_story',
          'speed_reader',
          'weekend_warrior',
          'words_100k',
        }),
      );

      await db.shelvesDao.deleteShelf(statsShelf.id);
      final afterDelete = await dao.queryMilestoneStats().getSingle();
      expect(afterDelete[MilestoneMetric.shelfCount], 0);
    });

    test('deleteAllFics also clears milestone unlocks', () async {
      await dao.createFic(createTestFicsCompanion());
      await db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024));

      await dao.deleteAllFics();

      expect(await db.milestonesDao.queryUnlocks().get(), isEmpty);
    });

    test('re-emits milestone stats when a shelf is created', () async {
      final shelfCounts = dao.queryMilestoneStats().watchSingle().map(
        (stats) => stats[MilestoneMetric.shelfCount],
      );
      final emitted = expectLater(shelfCounts, emitsInOrder([0, 1]));

      await pumpEventQueue();
      await db.shelvesDao.createShelf(createTestShelfCompanion(name: 'New Shelf'));
      await emitted;
    });
  });

  group('FicsDao.findFicForUrl', () {
    test('matches URL variants of the same story, preferring live over trashed', () async {
      final ao3 = await dao.createFic(
        createTestFicsCompanion(source: const Value('https://archiveofourown.org/works/123')),
      );
      final ffn = await dao.createFic(
        createTestFicsCompanion(source: const Value('https://www.fanfiction.net/s/456/1/old-slug')),
      );
      await dao.createFic(
        createTestFicsCompanion(source: const Value('https://archiveofourown.org/works/1234')),
      );
      final trashed = await dao.createFic(
        createTestFicsCompanion(
          source: const Value('https://siye.co.uk/viewstory.php?sid=789'),
          isDeleted: true,
        ),
      );

      expect(
        (await dao.findFicForUrl(
          'https://www.archiveofourown.org/works/123/chapters/9?view_adult=true',
        ))?.id,
        ao3.id,
      );
      expect((await dao.findFicForUrl('https://m.fanfiction.net/s/456/3/new-slug'))?.id, ffn.id);
      expect(
        (await dao.findFicForUrl('https://siye.co.uk/viewstory.php?sid=789&chapter=2'))?.id,
        trashed.id,
      );
      expect(await dao.findFicForUrl('https://archiveofourown.org/works/12'), isNull);
      expect(await dao.findFicForUrl('not a url'), isNull);
    });
  });
}
