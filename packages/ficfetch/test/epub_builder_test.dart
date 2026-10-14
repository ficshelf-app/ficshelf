import 'package:archive/archive.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficfetch/src/epub/xhtml.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

const _metadata = FicMetadata(
  title: 'A <Tale> & More',
  author: 'Some/One',
  source: 'https://archiveofourown.org/works/1',
  tags: ['Fluff', 'Angst'],
  site: Site.ao3,
  status: 'Completed',
  description: 'Summary & stuff',
);

const _content = FicContent(
  metadata: _metadata,
  chapters: [
    Chapter(index: 1, title: 'One', html: '<p>Hello<br>world</p><hr>'),
    Chapter(index: 2, title: 'Two & Three', html: '<p>Bye <i>now</i></p>'),
  ],
);

void main() {
  group('buildEpub', () {
    final epub = buildEpub(_content);
    final archive = ZipDecoder().decodeBytes(epub.bytes);

    test('names the file after title and author, sanitised', () {
      expect(epub.fileName, 'A _Tale_ & More - Some_One.epub');
    });

    test('mimetype is the first entry and stored uncompressed', () {
      final first = archive.files.first;
      expect(first.name, 'mimetype');
      expect(first.compression, CompressionType.none);
      expect(String.fromCharCodes(first.content), 'application/epub+zip');
    });

    test('every XML part is well formed', () {
      for (final file in archive.files.where((f) => f.name != 'mimetype')) {
        expect(
          () => XmlDocument.parse(String.fromCharCodes(file.content)),
          returnsNormally,
          reason: file.name,
        );
      }
    });

    test('spine and nav list every chapter', () {
      String read(String name) => String.fromCharCodes(
        archive.files.firstWhere((f) => f.name == name).content,
      );
      final opf = XmlDocument.parse(read('OEBPS/content.opf'));
      expect(opf.findAllElements('itemref'), hasLength(3));
      final nav = XmlDocument.parse(read('OEBPS/nav.xhtml'));
      expect(nav.findAllElements('a'), hasLength(2));
      expect(read('OEBPS/chapter_2.xhtml'), contains('Two &amp; Three'));
    });
  });

  group('toXhtml', () {
    test('closes void elements and escapes text', () {
      expect(toXhtml('a<br>b & c<hr>'), 'a<br/>b &amp; c<hr/>');
    });

    test('drops scripts and unwraps unknown tags', () {
      expect(
        toXhtml('<script>alert(1)</script><font color=red>hi</font>'),
        'hi',
      );
    });

    test('keeps only safe hrefs', () {
      expect(toXhtml('<a href="javascript:x" onclick="y">a</a>'), '<a>a</a>');
      expect(
        toXhtml('<a href="https://e.com/?a=1&b=2">a</a>'),
        '<a href="https://e.com/?a=1&amp;b=2">a</a>',
      );
    });
  });
}
