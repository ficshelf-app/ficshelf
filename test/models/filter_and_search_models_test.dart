import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/features/fics/library/data/filter_state.dart';
import 'package:ficshelf/features/fics/library/data/search_criteria.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilterState', () {
    test('initial parses route params and active count tracks combined filters', () {
      final state = FilterState.initial(
        status: 'reading',
        ficStatus: 'complete',
        rating: 4,
        preset: 'month',
        start: DateTime(2024, 1, 1),
        end: DateTime(2024, 1, 31),
        wMin: 1000,
        wMax: 5000,
      );

      expect(state.readStatus, ReadStatus.reading);
      expect(state.ficStatus, FicStatus.complete);
      expect(state.isActive, true);
      expect(state.activeCount, 5);
    });

    test('copyWith, equality, and sentinel-based ficStatus clearing work', () {
      const original = FilterState(readStatus: .unread, ficStatus: .ongoing, ratingMin: 2);
      final updated = original.copyWith(readStatus: .finished, wordsMin: 1000);
      final cleared = updated.copyWith(ficStatus: null);

      expect(updated.readStatus, ReadStatus.finished);
      expect(updated.wordsMin, 1000);
      expect(cleared.ficStatus, null);
      expect(original, isNot(updated));
      expect(const FilterState(readStatus: .unread, ficStatus: .ongoing, ratingMin: 2), original);
    });
  });

  group('SearchCriteria', () {
    test('isEmpty reflects all supported filters including word ranges', () {
      expect(const SearchCriteria().isEmpty, true);
      expect(const SearchCriteria(query: 'search').isEmpty, false);
      expect(const SearchCriteria(wordsMin: 10).isEmpty, false);
      expect(const SearchCriteria(wordsMax: 100).isEmpty, false);
    });

    test('copyWith preserves existing values and updates supplied ones', () {
      const criteria = SearchCriteria(query: 'tag', wordsMin: 1000);
      final updated = criteria.copyWith(wordsMax: 5000, shelfId: 'shelf-1');

      expect(updated.query, 'tag');
      expect(updated.wordsMin, 1000);
      expect(updated.wordsMax, 5000);
      expect(updated.shelfId, 'shelf-1');
      expect(updated.toString(), contains('wordsMax: 5000'));
    });
  });
}
