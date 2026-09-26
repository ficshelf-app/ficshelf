import 'dart:ui' as ui;

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;

void main() {
  Fic buildFic(String title, {String author = 'Author Name'}) => Fic(
    id: 'fic-$title',
    title: title,
    author: author,
    words: 120000,
    status: .ongoing,
    readStatus: .unread,
    tags: '[]',
    addedAt: DateTime.utc(2026),
    modifiedAt: DateTime.utc(2026),
    isDeleted: false,
  );

  // Mirrors the FNV-1a + Mulberry32 seeding in fic_cover.dart so the test can
  // pick titles that deterministically land on each of the six templates.
  int templateIndexFor(String title, String author) {
    var h = 0x811C9DC5;
    for (final unit in '${title.trim()}::${author.trim()}'.codeUnits) {
      h ^= unit;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    var a = h & 0xFFFFFFFF;
    a = (a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = a;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = ((t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF) ^ t;
    final first = ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
    return (first * 6).floor();
  }

  Map<int, String> titlesPerTemplate(String author) {
    final found = <int, String>{};
    for (var i = 0; i < 1000 && found.length < 6; i++) {
      final title = 'Title $i';
      found.putIfAbsent(templateIndexFor(title, author), () => title);
    }
    return found;
  }

  test('every template index is reachable by the seeding algorithm', () {
    final found = titlesPerTemplate('Author Name');
    expect(found.keys.toSet(), {0, 1, 2, 3, 4, 5});
  });

  testWidgets('renders every template without errors at thumbnail and large sizes', (tester) async {
    final titles = titlesPerTemplate('Author Name').values.toList();

    for (final size in const [Size(80, 120), Size(200, 300)]) {
      for (final title in titles) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: FicCover(fic: buildFic(title), width: size.width, height: size.height),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('handles long titles, single-word titles, and empty authors', (tester) async {
    const cases = [
      'A Very Long Fanfiction Title That Keeps Going And Going And Wraps Across Many Lines',
      'Oneshot',
      '',
    ];
    for (final title in cases) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: FicCover(fic: buildFic(title, author: ''), width: 140, height: 210),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('truncates long unbroken author names instead of overflowing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FicCover(
              fic: buildFic('Some Title', author: 'HarryPotterFanFicArchive_Archivist'),
              width: 140,
              height: 210,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('renderFicCoverPng rasterizes without a widget tree', (tester) async {
    final bytes = await tester.runAsync(
      () => renderFicCoverPng(buildFic('Render Test'), width: 180, height: 270),
    );
    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(0));
  });

  // [Picture.toImage] rasterizes a picture 1:1 and only clips to the requested
  // size — it does not scale. The cover is authored in a 300x450 virtual
  // canvas, so without an explicit scale the export lands unscaled in the
  // top-left of the 360x540 frame, leaving the right and bottom edges empty.
  // Every template must therefore paint opaque pixels out to all four edges.
  testWidgets('exported cover is opaque across the full width and height', (tester) async {
    const width = 360;
    const height = 540;

    for (final title in titlesPerTemplate('Author Name').values) {
      final rgba = await tester.runAsync(() async {
        final bytes = await renderFicCoverPng(buildFic(title), dark: true);
        expect(bytes, isNotNull);
        final codec = await ui.instantiateImageCodec(bytes!);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, width);
        expect(frame.image.height, height);
        final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
        frame.image.dispose();
        codec.dispose();
        return data!.buffer.asUint8List();
      });

      // Sample the centre row and centre column: both must be fully opaque,
      // i.e. the artwork reaches every edge of the exported frame.
      expect(rgba, isNotNull);
      final centreRow = height ~/ 2;
      final centreCol = width ~/ 2;
      final opaqueRow = List.generate(
        width,
        (x) => rgba![(centreRow * width + x) * 4 + 3] == 255,
        growable: false,
      );
      final opaqueCol = List.generate(
        height,
        (y) => rgba![(y * width + centreCol) * 4 + 3] == 255,
        growable: false,
      );

      expect(opaqueRow, everyElement(isTrue), reason: '"$title" has a gap in its centre row');
      expect(opaqueCol, everyElement(isTrue), reason: '"$title" has a gap in its centre column');
    }
  });
}
