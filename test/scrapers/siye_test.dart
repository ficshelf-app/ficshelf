import 'dart:io';

import 'package:test/test.dart';

import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/siye.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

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
  });
}
