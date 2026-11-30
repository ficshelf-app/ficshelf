import 'package:ficshelf/core/utils/word_equivalents.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WordUnit', () {
    test('cycles through all units in order', () {
      var unit = WordUnit.words;
      final seen = <WordUnit>[];
      for (var i = 0; i < WordUnit.values.length; i++) {
        seen.add(unit);
        unit = unit.next;
      }
      expect(seen, [
        WordUnit.words,
        WordUnit.readingTime,
        WordUnit.novels,
        WordUnit.lotr,
        WordUnit.harryPotter,
      ]);
      expect(unit, WordUnit.words);
    });

    test('formats zero and tiny word counts cleanly', () {
      expect(WordUnit.words.formatStatValue(0), '0');
      expect(WordUnit.readingTime.formatStatValue(0), '0m');
      expect(WordUnit.readingTime.formatCompactInline(100), '<1m read');
      expect(WordUnit.novels.formatCompactInline(80000), '1 novel');
      expect(WordUnit.harryPotter.formatStatValue(100), '<0.01×');
    });

    test('formats mid-size and ultra-top totals cleanly', () {
      expect(WordUnit.readingTime.formatStatValue(142500), '9h 30m');
      expect(WordUnit.novels.formatStatValue(142500), '1.8');
      expect(WordUnit.lotr.formatStatValue(481000), '1×');
      expect(WordUnit.lotr.formatStatValue(962000), '2×');
      expect(WordUnit.harryPotter.formatStatValue(2168340), '2×');
      expect(WordUnit.harryPotter.formatCompactInline(542085), '0.5× Harry Potter');
    });
  });
}
