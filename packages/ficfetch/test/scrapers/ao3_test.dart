import 'dart:io';

import 'package:test/test.dart';

import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/ao3.dart';
import 'package:ficfetch/src/exceptions.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  const url = 'https://archiveofourown.org/works/16957743';

  test('parses AO3 fixture', () {
    final html = _fixture('ao3_16957743.html');
    final meta = parseAo3(html, url);

    expect(meta.title, 'for as long as you need us');
    expect(meta.author, 'ballerinaroy');
    expect(meta.wordCount, 5873);
    expect(meta.chapterCount, 1);
    expect(meta.createdDate, '2018-12-12');
    expect(meta.updatedDate, '2018-12-12');
    expect(meta.site, Site.ao3);
    expect(meta.status, 'Completed');
    expect(
      meta.tags.any((t) => t.contains('Harry Potter/Ginny Weasley')),
      isTrue,
    );
    expect(meta.description, contains('It\u2019s always been the three of us'));
  });

  test('detects restricted work', () {
    final html = _fixture('ao3_restricted.html');
    expect(
      () => parseAo3(html, 'https://archiveofourown.org/works/12345'),
      throwsA(isA<AuthRequiredError>()),
    );
  });

  test('detects missing work', () {
    final html = '<html><body><p>Something went wrong</p></body></html>';
    expect(
      () => parseAo3(html, 'https://archiveofourown.org/works/99999999'),
      throwsA(isA<StoryNotFoundError>()),
    );
  });

  test('parses adult content warning page', () {
    final html = _fixture('ao3_adult_warning.html');
    final meta = parseAo3(html, 'https://archiveofourown.org/works/10057010');

    expect(meta.title, 'All the Young Dudes');
    expect(meta.author, 'MsKingBean89');
    expect(meta.wordCount, 526969);
    expect(meta.chapterCount, 188);
    expect(meta.createdDate, '2018-11-12');
    expect(meta.site, Site.ao3);
    expect(meta.status, 'Completed');
    expect(
      meta.tags.any((t) => t.contains('Sirius Black/Remus Lupin')),
      isTrue,
    );
    expect(meta.tags.any((t) => t.contains('Marauders')), isTrue);
    expect(meta.description, contains('LONG fic charting the marauders'));
  });

  test('validates session token format', () {
    expect(validateSessionToken('abc123+/=valid'), isTrue);
    expect(validateSessionToken('bad token!'), isFalse);
    expect(validateSessionToken(''), isFalse);
  });
}
