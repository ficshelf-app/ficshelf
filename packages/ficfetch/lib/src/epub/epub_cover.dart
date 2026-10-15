import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

const coverFileName = 'cover_ficfetch.png';
const _coverId = 'ficfetch-cover';

/// The `<meta>` EPUB 2 readers use to find the cover item.
const coverMetaElement = '<meta name="cover" content="$_coverId"/>';

/// The manifest `<item>` for the cover image.
String coverManifestItem({required bool epub3}) =>
    '<item id="$_coverId" href="$coverFileName" media-type="image/png"'
    '${epub3 ? ' properties="cover-image"' : ''}/>';

/// Adds [coverPng] as the cover of an existing EPUB (e.g. one built by FicHub).
///
/// An EPUB that already declares a cover is left untouched, and so is anything
/// that cannot be read as an EPUB: a cover is cosmetic, so it never costs the
/// caller the book.
Uint8List addEpubCover(Uint8List epub, Uint8List coverPng) {
  try {
    final archive = ZipDecoder().decodeBytes(epub);
    final container = archive.findFile('META-INF/container.xml');
    if (container == null) return epub;

    final opfPath = XmlDocument.parse(
      String.fromCharCodes(container.content),
    ).findAllElements('rootfile').first.getAttribute('full-path')!;
    final opfFile = archive.findFile(opfPath)!;
    final opf = XmlDocument.parse(String.fromCharCodes(opfFile.content));

    final package = opf.rootElement;
    final metadata = package.getElement('metadata')!;
    final manifest = package.getElement('manifest')!;
    final hasCover =
        metadata
            .findElements('meta')
            .any((m) => m.getAttribute('name') == 'cover') ||
        manifest
            .findElements('item')
            .any(
              (i) =>
                  (i.getAttribute('properties') ?? '').contains('cover-image'),
            );
    if (hasCover) return epub;

    final epub3 = (package.getAttribute('version') ?? '').startsWith('3');
    metadata.children.add(XmlDocumentFragment.parse(coverMetaElement));
    manifest.children.add(
      XmlDocumentFragment.parse(coverManifestItem(epub3: epub3)),
    );

    final opfDir = opfPath.contains('/')
        ? opfPath.substring(0, opfPath.lastIndexOf('/') + 1)
        : '';
    final bytes = Uint8List.fromList(utf8.encode(opf.toXmlString()));
    final rewritten = Archive();
    for (final file in archive.files) {
      rewritten.addFile(
        file.name == opfPath
            ? (ArchiveFile.bytes(opfPath, bytes)
                ..compression = file.compression)
            : file,
      );
    }
    rewritten.addFile(ArchiveFile.bytes('$opfDir$coverFileName', coverPng));
    return ZipEncoder().encodeBytes(rewritten);
  } on Object {
    return epub;
  }
}
