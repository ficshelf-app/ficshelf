import 'package:ficfetch/src/ffn/ffn_models.dart';
import 'package:ficfetch/src/scrapers/ffn.dart';
import 'package:test/test.dart';

const _source = 'https://www.fanfiction.net/s/14600638/1/';

Map<String, dynamic> _story({
  required List<int> ids,
  required List<String> names,
  required String pairs,
}) => {
  'Title': 'T',
  'UserName': 'A',
  'Category1': 'Harry Potter',
  'Category2': '',
  for (final (i, id) in ids.indexed) 'CharacterId${i + 1}': id,
  for (var i = ids.length; i < 4; i++) 'CharacterId${i + 1}': 0,
  'CharacterNames': names,
  'Pairs': pairs,
};

void main() {
  group('app API Pairs', () {
    test('decodes two pairs, in the order Pairs gives them', () {
      final meta = ffnStoryToMetadata(
        _story(
          ids: [1, 3, 7, 8],
          names: ['Harry P.', 'Hermione G.', 'James P.', 'Lily Evans P.'],
          pairs: '[[1,3],[8,7]]',
        ),
        source: _source,
      );

      expect(meta.pairings, ['Harry P./Hermione G.', 'Lily Evans P./James P.']);
      expect(meta.tags, [
        'Harry Potter',
        'Harry P.',
        'Hermione G.',
        'James P.',
        'Lily Evans P.',
      ]);
    });

    test('decodes a pair that is not the first two characters', () {
      final meta = ffnStoryToMetadata(
        _story(
          ids: [1, 3, 6],
          names: ['Harry P.', 'Hermione G.', 'Draco M.'],
          pairs: '[[3,6]]',
        ),
        source: _source,
      );

      expect(meta.pairings, ['Hermione G./Draco M.']);
    });

    test('empty Pairs means no pairings', () {
      final meta = ffnStoryToMetadata(
        _story(ids: [1, 3], names: ['Harry P.', 'Hermione G.'], pairs: ''),
        source: _source,
      );

      expect(meta.pairings, isEmpty);
    });

    test('drops a pair with an id it cannot name', () {
      final meta = ffnStoryToMetadata(
        _story(
          ids: [1, 3],
          names: ['Harry P.', 'Hermione G.'],
          pairs: '[[1,3],[3,99]]',
        ),
        source: _source,
      );

      expect(meta.pairings, ['Harry P./Hermione G.']);
    });

    test('gives up when names and ids disagree', () {
      final meta = ffnStoryToMetadata(
        _story(
          ids: [1, 3, 6],
          names: ['Harry P.', 'Hermione G.'],
          pairs: '[[3,6]]',
        ),
        source: _source,
      );

      expect(meta.pairings, isEmpty);
    });
  });

  group('splitFfnCharacters', () {
    test('reads a bracketed pairing beside loose characters', () {
      final split = splitFfnCharacters('[Harry P., Ginny W.] Ron W., Luna L.');

      expect(split.pairings, ['Harry P./Ginny W.']);
      expect(split.characters, ['Harry P.', 'Ginny W.', 'Ron W.', 'Luna L.']);
    });

    test('reads several pairings, including a triad', () {
      final split = splitFfnCharacters('[A B., C D.] [E F., G H., I J.]');

      expect(split.pairings, ['A B./C D.', 'E F./G H./I J.']);
    });

    test('finds none in a plain character list', () {
      final split = splitFfnCharacters('Harry P., Hermione G.');

      expect(split.pairings, isEmpty);
      expect(split.characters, ['Harry P.', 'Hermione G.']);
    });
  });
}
