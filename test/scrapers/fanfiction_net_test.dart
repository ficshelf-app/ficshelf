import 'dart:io';

import 'package:test/test.dart';

import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/fanfiction_net.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

void main() {
  test('parses FFN fixture', () {
    final html = _fixture('ffn_5782108.html');
    final meta = parseFfn(html, 'https://www.fanfiction.net/s/5782108/1/');

    expect(meta.title, 'Harry Potter and the Methods of Rationality');
    expect(meta.author, 'Less Wrong');
    expect(meta.wordCount, 661619);
    expect(meta.chapterCount, 122);
    expect(meta.createdDate, '2010-02-28');
    expect(meta.updatedDate, '2015-03-14');
    expect(meta.site, Site.fanfictionNet);
    expect(meta.status, 'Completed');
    expect(meta.tags, contains('Drama'));
    expect(meta.tags, contains('Humor'));
  });
}
