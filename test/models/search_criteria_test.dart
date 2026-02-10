import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchCriteria', () {
    test('should support wordsMin and wordsMax', () {
      final criteria = const SearchCriteria(wordsMin: 1000, wordsMax: 5000);

      expect(criteria.wordsMin, 1000);
      expect(criteria.wordsMax, 5000);
    });

    test('isEmpty should consider word count filters', () {
      expect(const SearchCriteria(wordsMin: 1000).isEmpty, false);
      expect(const SearchCriteria(wordsMax: 5000).isEmpty, false);
      expect(const SearchCriteria().isEmpty, true);
    });

    test('copyWith should update word count filters', () {
      const criteria = SearchCriteria(wordsMin: 1000);
      final updated = criteria.copyWith(wordsMax: 5000);

      expect(updated.wordsMin, 1000);
      expect(updated.wordsMax, 5000);
    });
  });
}
