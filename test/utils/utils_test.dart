import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('date_preset', () {
    test('labels and previous labels map known presets', () {
      expect(labelForPreset('month'), 'This Month');
      expect(labelForPreset('custom'), 'Custom');
      expect(labelForPresetPrevious('last_year'), 'two years ago');
      expect(labelForPresetPrevious('all'), isNull);
    });

    test('date ranges and previous periods align with the current runtime date', () {
      final now = DateTime.now();

      expect(startDateForPreset('month'), DateTime(now.year, now.month, 1));
      expect(endDateForPreset('month'), DateTime(now.year, now.month + 1, 1, 0, 0, -1));
      expect(startDateForPreset('last_month'), DateTime(now.year, now.month - 1, 1));
      expect(endDateForPreset('year'), DateTime(now.year + 1, 1, 1, 0, 0, -1));
      expect(previousStartDateForPreset('month'), DateTime(now.year, now.month - 1, 1));
      expect(previousEndDateForPreset('last_year'), DateTime(now.year - 1, 1, 1, 0, 0, -1));
    });

    test('invalid presets throw', () {
      expect(() => labelForPreset('bad'), throwsArgumentError);
      expect(() => startDateForPreset('bad'), throwsArgumentError);
      expect(() => previousEndDateForPreset('bad'), throwsArgumentError);
    });
  });

  group('ShelfColors', () {
    test('parses known colors, gray alias, and unknown values', () {
      expect(ShelfColors.parseColor('red'), ShelfColors.shelfColors['red']);
      expect(ShelfColors.parseColor('GRAY'), ShelfColors.shelfColors['grey']);
      expect(ShelfColors.parseColor('unknown'), isNull);
      expect(ShelfColors.parseColor(null), isNull);
    });
  });

  group('ShelfIcons', () {
    test('returns default icon for invalid names and reverse-looks up names', () {
      expect(ShelfIcons.getIcon(null), Icons.shelves);
      expect(ShelfIcons.getIcon('favorite'), Icons.favorite);
      expect(ShelfIcons.getName(Icons.favorite), 'favorite');
      expect(ShelfIcons.getName(const IconData(0xe000, fontFamily: 'MaterialIcons')), 'shelves');
    });
  });
}
