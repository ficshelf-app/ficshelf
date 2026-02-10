import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;
  late FicsDao dao;

  setUp(() async {
    db = createInMemoryDatabase();
    dao = db.ficsDao;

    await dao.createFic(
      FicsCompanion.insert(
        title: 'Short Story',
        author: 'Author A',
        words: 500,
        status: .complete,
        readStatus: .unread,
      ),
    );
    await dao.createFic(
      FicsCompanion.insert(
        title: 'Medium Story',
        author: 'Author B',
        words: 5000,
        status: .complete,
        readStatus: .unread,
      ),
    );
    await dao.createFic(
      FicsCompanion.insert(
        title: 'Long Story',
        author: 'Author C',
        words: 50000,
        status: .complete,
        readStatus: .unread,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('FicsDao - searchFics Word Count', () {
    test('filters by wordsMin', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(wordsMin: 1000),
            sortField: 'words',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 2);
      expect(results[0].title, 'Medium Story');
      expect(results[1].title, 'Long Story');
    });

    test('filters by wordsMax', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(wordsMax: 10000),
            sortField: 'words',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 2);
      expect(results[0].title, 'Short Story');
      expect(results[1].title, 'Medium Story');
    });

    test('filters by both wordsMin and wordsMax', () async {
      final results = await dao
          .searchFics(
            criteria: const SearchCriteria(wordsMin: 1000, wordsMax: 10000),
            sortField: 'words',
            sortDirection: 'asc',
            pageKey: 0,
            pageSize: 10,
          )
          .get();

      expect(results.length, 1);
      expect(results[0].title, 'Medium Story');
    });
  });
}
