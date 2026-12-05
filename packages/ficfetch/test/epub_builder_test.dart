import 'dart:convert';
import 'dart:typed_data';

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
  pairings: ['Harry/Ginny'],
  fandoms: ['Harry Potter'],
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
      for (final file in archive.files.where(
        (f) => f.name != 'mimetype' && !f.name.endsWith('.css'),
      )) {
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
      expect(nav.findAllElements('a'), hasLength(3));
      expect(read('OEBPS/chapter_2.xhtml'), contains('Two &amp; Three'));
    });
  });

  group('introduction', () {
    test('lists byline, summary, stats and source like FicHub', () {
      final archive = ZipDecoder().decodeBytes(buildEpub(_content).bytes);
      final page = String.fromCharCodes(
        archive.findFile('OEBPS/introduction.xhtml')!.content,
      );
      expect(page, contains('<h1>A &lt;Tale&gt; &amp; More</h1>'));
      expect(page, contains('<b>By: Some/One</b>'));
      expect(page, contains('<p>Summary &amp; stuff</p>'));
      expect(page, contains('<p>Status: Completed</p>'));
      expect(page, contains('<p>Fandoms: Harry Potter</p>'));
      expect(page, contains('<p>Relationships: Harry/Ginny</p>'));
      expect(page, contains('<p>Tags: Fluff, Angst</p>'));
      expect(page, isNot(contains('Characters:')));
      expect(page, isNot(contains('Words:')));
      expect(page, contains('Original source: <a href="https://'));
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

  group('cover', () {
    final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

    String read(Archive archive, String name) =>
        String.fromCharCodes(archive.findFile(name)!.content);

    test('buildEpub embeds the cover and declares it in the OPF', () {
      final archive = ZipDecoder().decodeBytes(
        buildEpub(_content, coverPng: png).bytes,
      );

      expect(archive.findFile('OEBPS/cover_ficfetch.png')!.content, png);
      final opf = XmlDocument.parse(read(archive, 'OEBPS/content.opf'));
      expect(
        opf
            .findAllElements('item')
            .where((i) => i.getAttribute('properties') == 'cover-image'),
        hasLength(1),
      );
      expect(
        opf
            .findAllElements('meta')
            .any((m) => m.getAttribute('name') == 'cover'),
        isTrue,
      );
    });

    test('addEpubCover adds a cover to an EPUB that has none', () {
      final plain = buildEpub(_content).bytes;

      final archive = ZipDecoder().decodeBytes(addEpubCover(plain, png));

      expect(archive.files.first.name, 'mimetype');
      expect(archive.files.first.compression, CompressionType.none);
      expect(archive.findFile('OEBPS/cover_ficfetch.png')!.content, png);
      expect(read(archive, 'OEBPS/content.opf'), contains('cover-image'));
      expect(
        () => XmlDocument.parse(read(archive, 'OEBPS/content.opf')),
        returnsNormally,
      );
    });

    test('addEpubCover keeps a non-ASCII title intact', () {
      const title = 'Café – 東京';
      final plain = buildEpub(
        const FicContent(
          metadata: FicMetadata(
            title: title,
            author: 'Zoë',
            source: 'https://archiveofourown.org/works/1',
            tags: [],
            site: Site.ao3,
            status: 'Completed',
          ),
          chapters: [Chapter(index: 1, title: 'One', html: '<p>x</p>')],
        ),
      ).bytes;

      final archive = ZipDecoder().decodeBytes(addEpubCover(plain, png));
      final opf = XmlDocument.parse(
        utf8.decode(archive.findFile('OEBPS/content.opf')!.content),
      );

      expect(opf.findAllElements('dc:title').single.innerText, title);
      expect(opf.findAllElements('dc:creator').single.innerText, 'Zoë');
    });

    test('addEpubCover keeps an existing cover and ignores non-EPUBs', () {
      final covered = buildEpub(_content, coverPng: png).bytes;
      final other = Uint8List.fromList([9, 9, 9]);

      expect(addEpubCover(covered, other), covered);
      expect(addEpubCover(other, png), other);
    });
  });
}
