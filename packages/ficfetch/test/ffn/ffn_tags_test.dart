import 'dart:convert';

import 'package:ficfetch/src/ffn/ffn_models.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/ffn.dart';
import 'package:ficfetch/src/scrapers/fichub.dart';
import 'package:test/test.dart';

import '../test_helper.dart';

const _url = 'https://www.fanfiction.net/s/5782108/1/';

void main() {
  test('every source tags one FFN story identically', () {
    final scraped = parseFfn(fixture('ffn_5782108.html'), _url);
    final fichub = parseFichub(
      jsonDecode(fixture('fichub_ffn.json')) as Map<String, dynamic>,
      canonicalUrl: _url,
      site: Site.ffn,
    );
    final appApi = ffnStoryToMetadata({
      'Title': 'Harry Potter and the Methods of Rationality',
      'UserName': 'Less Wrong',
      'Category1': 'Harry Potter',
      'Category2': '',
      'CharacterNames': ['Harry P.', 'Hermione G.'],
      'GenreId1': 4,
      'GenreId2': 3,
    }, source: _url);

    for (final meta in [scraped, fichub, appApi]) {
      expect(meta.tags, ['Drama', 'Humor']);
      expect(meta.fandoms, ['Harry Potter']);
      expect(meta.characters, ['Harry P.', 'Hermione G.']);
    }
  });

  test('app API drops the genre ids the site does not display', () {
    final meta = ffnStoryToMetadata({
      'Title': 'A Story',
      'UserName': 'Some Author',
      'GenreId1': 6,
      'GenreId2': 1,
    }, source: _url);

    expect(meta.tags, ['Adventure']);
  });
}
