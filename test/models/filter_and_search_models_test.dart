import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/features/library/data/filter_state.dart';
import 'package:ficshelf/features/library/data/search_criteria.dart';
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
  });

  group('SearchCriteria', () {
    test('isEmpty reflects all supported filters including word ranges', () {
      expect(const SearchCriteria().isEmpty, true);
      expect(const SearchCriteria(query: 'search').isEmpty, false);
      expect(const SearchCriteria(wordsMin: 10).isEmpty, false);
      expect(const SearchCriteria(wordsMax: 100).isEmpty, false);
    });
  });
}
