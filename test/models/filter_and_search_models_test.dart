import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/model/search_criteria.dart';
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
        wMin: 1000,
        wMax: 5000,
      );

      expect(criteria.query, 'hero');
      expect(criteria.shelfId, 'shelf-123');
      expect(criteria.readStatus, ReadStatus.reading);
      expect(criteria.ficStatus, FicStatus.complete);
      expect(criteria.isActive, true);
      expect(criteria.activeCount, 5);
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

    test('criteria with the same date preset are equal without resolving its bounds', () {
      const first = SearchCriteria(datePreset: 'unknown');
      const second = SearchCriteria(datePreset: 'unknown');

      expect(first, equals(second));
    });
  });
}
