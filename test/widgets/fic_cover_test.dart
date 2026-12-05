import 'dart:io';
import 'dart:ui' as ui;

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:ficshelf/core/widgets/domain/cover_layout.dart';
import 'package:ficshelf/core/widgets/domain/cover_templates.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Fic buildFic(String title, {String author = 'Author Name'}) => Fic(
    id: 'fic-$title',
    title: title,
    author: author,
    words: 120000,
    status: .ongoing,
    readStatus: .unread,
    tags: '[]',
    pairings: '[]',
    addedAt: DateTime.utc(2026),
    modifiedAt: DateTime.utc(2026),
    isDeleted: false,
  );

  int templateIndexFor(String title, String author) => pickCoverTemplateIndex(
    CoverRandom(CoverRandom.hashString('${title.trim()}::${author.trim()}')),
  );

  Map<int, String> titlesPerTemplate(String author) {
    final found = <int, String>{};
    for (var i = 0; i < 5000 && found.length < coverTemplateCount; i++) {
      final title = 'Title $i';
      found.putIfAbsent(templateIndexFor(title, author), () => title);
    }
    return found;
  }

  setUpAll(() async {
    final loader = FontLoader('EBGaramond');
    for (final file in const ['EBGaramond-Regular.ttf', 'EBGaramond-SemiBold.ttf']) {
      loader.addFont(
        Future.syncValue(ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync())),
      );
    }
    await loader.load();
  });

  tearDown(() => debugCoverStackSink = null);

  testWidgets('renders every template without errors at thumbnail and large sizes', (tester) async {
    final titles = titlesPerTemplate('Author Name').values.toList();

    for (final size in const [Size(80, 120), Size(200, 300)]) {
      for (final title in titles) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: FicCover(fic: buildFic(title), width: size.width),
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
              child: FicCover(fic: buildFic(title, author: ''), width: 140),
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
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('renderFicCoverPng rasterizes at EPUB dimensions without a widget tree', (
    tester,
  ) async {
    final bytes = await tester.runAsync(
      () => renderFicCoverPng(buildFic('Render Test'), width: 800, height: 1200),
    );
    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(0));
  });

  test('all templates stay within zones without element overlap', () {
    const cases = [
      ('Hope', 'Lin'),
      (
        'And So the Twenty Words Went Marching Down the Long Road Toward the Sea Where Nobody Ever Waited for Them',
        'Rhiannon Ashworth-Blackwood of the North',
      ),
      ('Antidisestablishmentarianism', 'sunlit_orchard_of_forgotten_dreams'),
      ('Мастер и Маргарита', 'Булгаков'),
      ('', ''),
    ];

    for (var templateIndex = 0; templateIndex < coverTemplateCount; templateIndex++) {
      for (final isDark in [false, true]) {
        for (final (title, author) in cases) {
          final stacks = <CoverStackLayout>[];
          debugCoverStackSink = stacks.add;
          final rec = ui.PictureRecorder();
          final rand = CoverRandom(CoverRandom.hashString('$title::$author'));
          drawCoverTemplate(
            ui.Canvas(rec),
            rand,
            title,
            author,
            isDark,
            templateIndex: templateIndex,
          );
          rec.endRecording().dispose();

          expect(stacks, isNotEmpty, reason: 'template $templateIndex dark=$isDark');
          for (final stack in stacks) {
            expect(
              stack.overflows,
              isFalse,
              reason: 'overflow in template $templateIndex ($title / $author)',
            );
          }
          final rects = [for (final s in stacks) ...s.rects];
          for (var i = 0; i < rects.length; i++) {
            for (var j = i + 1; j < rects.length; j++) {
              expect(
                rects[i].deflate(0.5).overlaps(rects[j].deflate(0.5)),
                isFalse,
                reason: 'overlap in template $templateIndex ($title / $author)',
              );
            }
          }
        }
      }
    }
  });

  test('arch and watermark templates are weighted less common than standard templates', () {
    const archIndex = 3;
    const watermarkIndex = 8;
    expect(coverTemplateWeights[archIndex], lessThan(coverTemplateWeights.first));
    expect(coverTemplateWeights[watermarkIndex], lessThan(coverTemplateWeights.first));

    final counts = List<int>.filled(coverTemplateCount, 0);
    for (var i = 0; i < 2900; i++) {
      final idx = templateIndexFor('Sample Fic $i', 'Author ${i % 17}');
      counts[idx]++;
    }

    for (var i = 0; i < coverTemplateCount; i++) {
      expect(counts[i], greaterThan(0), reason: 'template $i was never picked');
    }

    final standardCounts = [
      for (var i = 0; i < coverTemplateCount; i++)
        if (i != archIndex && i != watermarkIndex) counts[i],
    ];
    final meanStandard = standardCounts.reduce((a, b) => a + b) / standardCounts.length;
    expect(counts[archIndex], lessThan(meanStandard * 0.6));
    expect(counts[watermarkIndex], lessThan(meanStandard * 0.6));
  });

  test('folio medallion initial is visually centered vertically and horizontally', () async {
    const center = Offset(150, 102);
    for (final title in const ['Echoes', 'Harbor', 'Oceans', 'Meridian', 'Winter']) {
      final rec = ui.PictureRecorder();
      drawCoverTemplate(
        ui.Canvas(rec),
        CoverRandom(CoverRandom.hashString('$title::Author')),
        title,
        'Author',
        false,
        templateIndex: 2,
      );
      final pic = rec.endRecording();
      final img = await pic.toImage(coverCanvasWidth.toInt(), coverCanvasHeight.toInt());
      final bd = await img.toByteData();
      final bytes = bd!.buffer.asUint8List();
      final w = coverCanvasWidth.toInt();

      int pixelDiff(int x, int y, int r0, int g0, int b0) {
        final i = (y * w + x) * 4;
        return (bytes[i] - r0).abs() + (bytes[i + 1] - g0).abs() + (bytes[i + 2] - b0).abs();
      }

      // Sample solid medallion fill just above the glyph, inside all 3 shapes.
      final fillIdx = (66 * w + 150) * 4;
      final r0 = bytes[fillIdx];
      final g0 = bytes[fillIdx + 1];
      final b0 = bytes[fillIdx + 2];

      var minX = w;
      var maxX = -1;
      var minY = coverCanvasHeight.toInt();
      var maxY = -1;
      for (var y = 70; y <= 134; y++) {
        for (var x = 115; x <= 185; x++) {
          final dx = (x - center.dx).abs();
          final dy = (y - center.dy).abs();
          if (dx + dy <= 48 && dx * dx + dy * dy <= 42 * 42 && pixelDiff(x, y, r0, g0, b0) > 40) {
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }
      pic.dispose();
      img.dispose();

      final inkCenter = Offset((minX + maxX) / 2.0, (minY + maxY) / 2.0);
      expect(
        (inkCenter.dy - center.dy).abs(),
        lessThanOrEqualTo(1.5),
        reason: '$title vertical center ${inkCenter.dy} vs ${center.dy}',
      );
      expect(
        (inkCenter.dx - center.dx).abs(),
        lessThanOrEqualTo(1.5),
        reason: '$title horizontal center ${inkCenter.dx} vs ${center.dx}',
      );
    }
  });

  test('does not truncate with ellipsis when downscaling fits the full text', () {
    const config = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.12,
      centerY: 212,
      style: TextStyle(fontFamily: 'EBGaramond', fontWeight: FontWeight.w600),
      color: Color(0xFFFFFFFF),
      perLineScale: true,
    );
    final res = CoverTextEngine.fitText(rawText: 'A Name Reclaimed', config: config);
    expect(res.lines.any((line) => line.contains('…')), isFalse);
    expect(res.lines, contains('Reclaimed'));
  });
}
