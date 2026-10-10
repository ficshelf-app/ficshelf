import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/features/library/data/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchCriteria', () {
    test('fromRouteParams parses route params and active count tracks combined filters', () {
      final criteria = SearchCriteria.fromRouteParams(
        query: 'hero',
        shelfId: 'shelf-123',
        status: 'reading',
        ficStatus: 'complete',
        rating: 4,
        preset: 'month',
        start: DateTime.utc(2024, 1, 1),
        end: DateTime.utc(2024, 1, 31),
        wMin: 1000,
        wMax: 5000,
      );

      expect(criteria.query, 'hero');
      expect(criteria.shelfId, 'shelf-123');
      expect(criteria.readStatus, ReadStatus.reading);
      expect(criteria.ficStatus, FicStatus.complete);
      expect(criteria.isActive, true);
      expect(criteria.activeCount, 5);
      expect(criteria.isEmpty, false);
    });

    test('isEmpty reflects all supported filters including word ranges', () {
      expect(const SearchCriteria().isEmpty, true);
      expect(const SearchCriteria(query: 'search').isEmpty, false);
      expect(const SearchCriteria(wordsMin: 10).isEmpty, false);
      expect(const SearchCriteria(wordsMax: 100).isEmpty, false);
    });

    test('clearFilters clears filter properties while preserving query and shelfId', () {
      const criteria = SearchCriteria(
        query: 'search',
        shelfId: 'favorites',
        readStatus: ReadStatus.reading,
        ratingMin: 4,
      );

      final cleared = criteria.clearFilters();
      expect(cleared.query, 'search');
      expect(cleared.shelfId, 'favorites');
      expect(cleared.readStatus, isNull);
      expect(cleared.ratingMin, isNull);
      expect(cleared.isActive, false);
    });

    test('copyWith allows setting values to null with sentinel pattern', () {
      const criteria = SearchCriteria(
        query: 'search',
        ratingMin: 4,
        readStatus: ReadStatus.finished,
      );

      final updated = criteria.copyWith(ratingMin: null);
      expect(updated.query, 'search');
      expect(updated.readStatus, ReadStatus.finished);
      expect(updated.ratingMin, isNull);
    });

    test('value equality and hashCode match for identical field values', () {
      const first = SearchCriteria(query: 'test', readStatus: ReadStatus.reading, ratingMin: 3);
      const second = SearchCriteria(query: 'test', readStatus: ReadStatus.reading, ratingMin: 3);
      const different = SearchCriteria(query: 'test', readStatus: ReadStatus.unread, ratingMin: 3);

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(first, isNot(equals(different)));
    });
  });
}
