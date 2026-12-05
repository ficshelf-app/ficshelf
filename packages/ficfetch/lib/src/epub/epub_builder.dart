import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models.dart';
import '../scrapers/common.dart';
import 'epub_cover.dart';
import 'xhtml.dart';

const _xmlDecl = '<?xml version="1.0" encoding="utf-8"?>\n';
const _xhtmlNs = 'xmlns="http://www.w3.org/1999/xhtml"';
const _epubNs = 'xmlns:epub="http://www.idpf.org/2007/ops"';

/// Builds an EPUB 3 from [content]: an introduction page, a navigation document, and
/// one XHTML file per chapter. [coverPng], if given, becomes the cover image.
FicEpub buildEpub(FicContent content, {Uint8List? coverPng}) {
  final meta = content.metadata;
  final chapters = content.chapters;

  final archive = Archive()
    ..addFile(_stored('mimetype', 'application/epub+zip'))
    ..addFile(ArchiveFile.string('META-INF/container.xml', _container))
    ..addFile(
      ArchiveFile.string(
        'OEBPS/content.opf',
        _opf(content, hasCover: coverPng != null),
      ),
    )
    ..addFile(ArchiveFile.string('OEBPS/nav.xhtml', _nav(chapters)))
    ..addFile(ArchiveFile.string('OEBPS/style/main.css', _css))
    ..addFile(
      ArchiveFile.string('OEBPS/introduction.xhtml', _introduction(meta)),
    );
  if (coverPng != null) {
    archive.addFile(ArchiveFile.bytes('OEBPS/$coverFileName', coverPng));
  }
  for (final chapter in chapters) {
    archive.addFile(
      ArchiveFile.string(
        'OEBPS/${_chapterFile(chapter)}',
        _page(
          chapter.title,
          '<h2>${escapeXml(chapter.title)}</h2>\n'
          '${toXhtml(chapter.html)}',
        ),
      ),
    );
  }

  return FicEpub(
    bytes: ZipEncoder().encodeBytes(archive),
    fileName:
        '${sanitizeFilename(meta.title)} - ${sanitizeFilename(meta.author)}.epub',
    metadata: meta,
  );
}

ArchiveFile _stored(String name, String text) {
  final bytes = utf8.encode(text);
  return ArchiveFile.noCompress(name, bytes.length, bytes);
}

String _chapterFile(Chapter chapter) => 'chapter_${chapter.index}.xhtml';

String _page(String title, String body) =>
    '$_xmlDecl<!DOCTYPE html>\n'
    '<html $_xhtmlNs $_epubNs lang="en"><head><meta charset="utf-8"/>'
    '<title>${escapeXml(title)}</title>'
    '<link href="style/main.css" rel="stylesheet" type="text/css"/></head>'
    '<body>\n$body\n</body></html>';

const _css = '''
body { font-family: Verdana, Helvetica, Arial, sans-serif; }
h1 { text-align: center; }
h2 { text-align: left; font-weight: bold; }
''';

const _container =
    '$_xmlDecl<container version="1.0" '
    'xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
    '<rootfile full-path="OEBPS/content.opf" '
    'media-type="application/oebps-package+xml"/></rootfiles></container>';

String _opf(FicContent content, {required bool hasCover}) {
  final meta = content.metadata;
  final modified =
      '${DateTime.now().toUtc().toIso8601String().split('.').first}Z';
  final manifest = StringBuffer()
    ..write(
      '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" '
      'properties="nav"/>',
    )
    ..write(
      '<item id="introduction" href="introduction.xhtml" '
      'media-type="application/xhtml+xml"/>',
    )
    ..write('<item id="css" href="style/main.css" media-type="text/css"/>');
  if (hasCover) manifest.write(coverManifestItem(epub3: true));
  final spine = StringBuffer('<itemref idref="introduction"/>');
  for (final chapter in content.chapters) {
    manifest.write(
      '<item id="c${chapter.index}" '
      'href="${_chapterFile(chapter)}" media-type="application/xhtml+xml"/>',
    );
    spine.write('<itemref idref="c${chapter.index}"/>');
  }
  return '$_xmlDecl<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
      'unique-identifier="id"><metadata '
      'xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '<dc:identifier id="id">${escapeXml(meta.source)}</dc:identifier>'
      '<dc:title>${escapeXml(meta.title)}</dc:title>'
      '<dc:creator>${escapeXml(meta.author)}</dc:creator>'
      '<dc:language>en</dc:language>'
      '<meta property="dcterms:modified">$modified</meta>'
      '${hasCover ? coverMetaElement : ''}'
      '</metadata><manifest>$manifest</manifest>'
      '<spine>$spine</spine></package>';
}

String _nav(List<Chapter> chapters) {
  final items = [
    '<li><a href="introduction.xhtml">Introduction</a></li>',
    ...chapters.map(
      (c) => '<li><a href="${_chapterFile(c)}">${escapeXml(c.title)}</a></li>',
    ),
  ].join();
  return _page(
    'Contents',
    '<nav epub:type="toc"><h2>Contents</h2><ol>$items</ol></nav>',
  );
}

String _introduction(FicMetadata meta) {
  String line(String label, String? value) =>
      value == null ? '' : '<p>$label: ${escapeXml(value)}</p>\n';
  String list(String label, List<String> values) =>
      line(label, values.isEmpty ? null : values.join(', '));
  final description = meta.description;
  final source = escapeXml(meta.source);
  return _page(
    'Introduction',
    '<h1>${escapeXml(meta.title)}</h1>\n'
        '<p><b>By: ${escapeXml(meta.author)}</b></p>\n'
        '${description == null ? '' : '<p>${escapeXml(description)}</p>\n'}'
        '${line('Status', meta.status)}'
        '${line('Published', meta.createdDate)}'
        '${line('Updated', meta.updatedDate)}'
        '${line('Words', meta.wordCount?.toString())}'
        '${line('Chapters', meta.chapterCount?.toString())}'
        '${list('Fandoms', meta.fandoms)}'
        '${list('Relationships', meta.pairings)}'
        '${list('Characters', meta.characters)}'
        '${list('Tags', meta.tags)}'
        '<p>Original source: <a href="$source">$source</a></p>\n'
        '<p>Exported with ficshelf</p>',
  );
}
