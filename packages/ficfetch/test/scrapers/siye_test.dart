import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/siye.dart';

import '../test_helper.dart';

String _fixture(String name) => fixture(name);

void main() {
  test('parses SIYE fixture', () {
    final storyHtml = _fixture('siye_130812.html');
    final authorHtml = _fixture('siye_author_130812.html');
    final meta = parseSiye(
      storyHtml,
      authorHtml,
      'https://siye.co.uk/viewstory.php?sid=130812',
    );

    expect(meta.title, 'What the Room Required');
    expect(meta.author, 'Gin110881');
    expect(meta.wordCount, 2192);
    expect(meta.chapterCount, 1);
    expect(meta.createdDate, '2026-02-20');
    expect(meta.updatedDate, '2026-02-20');
    expect(meta.site, Site.siye);
    expect(meta.status, 'Completed');
    expect(meta.tags, contains('Romance'));
    expect(meta.fandoms, ['Harry Potter']);
    expect(meta.pairings, ['Harry Potter/Ginny Weasley']);
    expect(meta.characters, isEmpty);
  });

  test('splits the characters line around the implied Harry/Ginny', () {
    final meta = parseSiye(
      _fixture('siye_130812.html').replaceFirst(
        'Characters:</b>Harry/Ginny<br>',
        'Characters:</b>Ginny/Harry, Ron/Hermione, Luna<br>',
      ),
      _fixture('siye_author_130812.html'),
      'https://siye.co.uk/viewstory.php?sid=130812',
    );

    expect(meta.pairings, ['Harry Potter/Ginny Weasley', 'Ron/Hermione']);
    expect(meta.characters, ['Luna']);
  });

  test('keeps every summary paragraph, separated by blank lines', () {
    final meta = parseSiye(
      _fixture('siye_130812.html'),
      _fixture('siye_author_130812.html'),
      'https://siye.co.uk/viewstory.php?sid=130812',
    );

    expect(
      meta.description,
      endsWith(
        'could avoid.\n\nThe secret of their very first kiss.\n\n'
        'Written for The Locked Room Challenge (2026-1).',
      ),
    );
  });

  group('parseSiyeChapters', () {
    test('splits the printable view on chapter markers', () {
      final chapters = parseSiyeChapters(_fixture('siye_print_130301.html'));

      expect(chapters.map((c) => c.index), [1, 2]);
      expect(chapters.map((c) => c.title), [
        'Chapter 1: Grim Old Place',
        'Chapter 2: Mirror, Mirror on the Wall',
      ]);
      expect(chapters.first.html, contains("Author's Notes"));
      expect(chapters.last.html, contains('Harry and Ron had picked up'));
    });

    test('drops index links and the trailing disclaimer', () {
      final chapters = parseSiyeChapters(_fixture('siye_print_130301.html'));

      for (final chapter in chapters) {
        expect(chapter.html, isNot(contains('Back to index')));
        expect(chapter.html, isNot(contains('Disclaimer')));
      }
    });

    test('falls back to one chapter when there are no markers', () {
      final chapters = parseSiyeChapters('<p>just text</p>');

      expect(chapters, hasLength(1));
      expect(chapters.single.html, '<p>just text</p>');
    });
  });

  test('fetchSiyeContent adds the print view to the metadata fetch', () async {
    final printRequests = <Uri>[];
    final client = MockClient((request) async {
      final query = request.url.queryParameters;
      if (query['action'] == 'printable') {
        printRequests.add(request.url);
        return http.Response.bytes(
          utf8.encode(_fixture('siye_print_130301.html')),
          200,
        );
      }
      return http.Response.bytes(
        utf8.encode(
          _fixture(
            request.url.path.contains('viewuser')
                ? 'siye_author_130812.html'
                : 'siye_130812.html',
          ),
        ),
        200,
      );
    });

    final content = await fetchSiyeContent(
      client,
      'https://siye.co.uk/viewstory.php?sid=130812',
    );

    expect(printRequests.single.queryParameters['chapter'], 'all');
    expect(content.metadata.title, 'What the Room Required');
    expect(content.chapters, hasLength(2));
  });
}
