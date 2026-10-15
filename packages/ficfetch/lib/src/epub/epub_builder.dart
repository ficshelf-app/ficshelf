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

/// Builds an EPUB 3 from [content]: a title page, a navigation document, and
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
    ..addFile(ArchiveFile.string('OEBPS/title.xhtml', _titlePage(meta)));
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
    '<title>${escapeXml(title)}</title></head>'
    '<body>\n$body\n</body></html>';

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
      '<item id="title" href="title.xhtml" '
      'media-type="application/xhtml+xml"/>',
    );
  if (hasCover) manifest.write(coverManifestItem(epub3: true));
  final spine = StringBuffer('<itemref idref="title"/>');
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
  final items = chapters
      .map(
        (c) =>
            '<li><a href="${_chapterFile(c)}">${escapeXml(c.title)}</a></li>',
      )
      .join();
  return _page(
    'Contents',
    '<nav epub:type="toc"><h2>Contents</h2><ol>$items</ol></nav>',
  );
}

String _titlePage(FicMetadata meta) {
  final description = meta.description;
  return _page(
    meta.title,
    '<h1>${escapeXml(meta.title)}</h1>\n'
    '<p>by ${escapeXml(meta.author)}</p>\n'
    '${description == null ? '' : '<p>${escapeXml(description)}</p>\n'}'
    '${meta.tags.isEmpty ? '' : '<p>${escapeXml(meta.tags.join(', '))}</p>\n'}'
    '<p><a href="${escapeXml(meta.source)}">${escapeXml(meta.source)}</a></p>',
  );
}
