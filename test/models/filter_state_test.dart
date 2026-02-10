import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilterState', () {
    test('FilterState.initial creates correct state', () {
      final state = FilterState.initial(
        status: 'reading',
        rating: 4,
        preset: 'this_week',
        wMin: 1000,
      );

      expect(state.readStatus, ReadStatus.reading);
      expect(state.ratingMin, 4);
      expect(state.datePreset, 'this_week');
      expect(state.wordsMin, 1000);
      expect(state.wordsMax, isNull);
    });

    test('copyWith updates fields correctly', () {
      const state = FilterState(readStatus: .unread);
      final updated = state.copyWith(readStatus: .finished, ratingMin: 5);

      expect(updated.readStatus, ReadStatus.finished);
      expect(updated.ratingMin, 5);
    });

    test('equality works correctly', () {
      final state1 = const FilterState(readStatus: .reading, ratingMin: 3);
      final state2 = const FilterState(readStatus: .reading, ratingMin: 3);
      final state3 = const FilterState(readStatus: .reading, ratingMin: 4);

      expect(state1, state2);
      expect(state1, isNot(state3));
    });
  });
}
