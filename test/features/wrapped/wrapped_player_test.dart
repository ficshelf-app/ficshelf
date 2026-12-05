import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/wrapped/slides/author_slide.dart';
import 'package:ficshelf/features/wrapped/slides/clock_slide.dart';
import 'package:ficshelf/features/wrapped/slides/closing_slide.dart';
import 'package:ficshelf/features/wrapped/slides/critic_slide.dart';
import 'package:ficshelf/features/wrapped/slides/extremes_slide.dart';
import 'package:ficshelf/features/wrapped/slides/hours_slide.dart';
import 'package:ficshelf/features/wrapped/slides/intro_slide.dart';
import 'package:ficshelf/features/wrapped/slides/milestones_slide.dart';
import 'package:ficshelf/features/wrapped/slides/patience_slide.dart';
import 'package:ficshelf/features/wrapped/slides/season_slide.dart';
import 'package:ficshelf/features/wrapped/slides/ship_slide.dart';
import 'package:ficshelf/features/wrapped/slides/tags_slide.dart';
import 'package:ficshelf/features/wrapped/slides/unfinished_slide.dart';
import 'package:ficshelf/features/wrapped/slides/words_slide.dart';
import 'package:ficshelf/features/wrapped/widgets/wrapped_player.dart';
import 'package:ficshelf/features/wrapped/wrapped_deck.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats_query.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/test_harness.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.syncValue(ByteData.sublistView(File(path).readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  late Database db;

  setUpAll(() async {
    await _loadFont('RobotoFlex', ['assets/fonts/RobotoFlex.ttf']);
    await _loadFont('EBGaramond', [
      'assets/fonts/EBGaramond-Regular.ttf',
      'assets/fonts/EBGaramond-SemiBold.ttf',
    ]);
  });

  setUp(() => db = createInMemoryDatabase());
  tearDown(() => db.close());

  Future<WrappedStats> seed({
    required int fics,
    required int months,
    required int words,
    bool engaged = false,
  }) async {
    for (var i = 0; i < fics; i++) {
      final finishedAt = DateTime(2026, 1 + i % months, 10, 22);
      await db.ficsDao.createFic(
        createTestFicsCompanion(
          title: 'Fic $i',
          author: 'Author ${i % 3}',
          words: engaged ? words * (1 + i % 4) : words,
          readStatus: .finished,
          finishedAt: Value(finishedAt.toUtc()),
          addedAt: engaged ? finishedAt.subtract(Duration(days: i + 1)).toUtc() : null,
          rating: Value(engaged ? 2 + i % 5 * 2 : null),
          review: Value(engaged && i.isEven ? 'Loved it' : null),
          tags: engaged ? '["Slow Burn", "Fluff", "Found Family"]' : null,
          pairings: engaged ? '["Draco Malfoy/Harry Potter"]' : null,
        ),
      );
    }
    if (engaged) {
      await db.ficsDao.createFic(
        createTestFicsCompanion(
          title: 'Walked Away',
          readStatus: .abandoned,
          readChapter: const Value(4),
          modifiedAt: DateTime(2026, 6).toUtc(),
        ),
      );
      await db.milestonesDao.insertUnlocks(['night_owl', 'fics_1'], DateTime(2026, 2).toUtc());
    }
    return await db.loadWrappedStats(2026);
  }

  List<WrappedSlide> deckFor(
    WrappedStats stats, {
    List<int> years = const [],
    ValueChanged<int>? onPlayYear,
  }) => buildWrappedDeck(stats, years: years, onPlayYear: onPlayYear ?? (_) {});

  test('an engaged heavy reader gets every slide', () async {
    final deck = deckFor(await seed(fics: 40, months: 12, words: 120000, engaged: true));

    expect(deck.map((s) => s.runtimeType), [
      IntroSlide,
      WordsSlide,
      HoursSlide,
      SeasonSlide,
      ClockSlide,
      TagsSlide,
      ShipSlide,
      AuthorSlide,
      ExtremesSlide,
      PatienceSlide,
      CriticSlide,
      UnfinishedSlide,
      MilestonesSlide,
      ClosingSlide,
    ]);
  });

  test('a light reader in one month skips the slides they have no data for', () async {
    final deck = deckFor(await seed(fics: 5, months: 1, words: 4000));

    expect(deck.map((s) => s.runtimeType), [
      IntroSlide,
      WordsSlide,
      HoursSlide,
      ClockSlide,
      AuthorSlide,
      ClosingSlide,
    ]);
  });

  test('war and peace is the yardstick for millions of words', () {
    expect(yardstickFor(4812330)?.title, 'War and Peace');
    expect(yardstickFor(100000)?.title, 'The Great Gatsby');
    expect(yardstickFor(50000), isNull);
  });

  for (final (size, insets) in [
    (const Size(390, 844), const FakeViewPadding(top: 47, bottom: 34)),
    (const Size(360, 640), const FakeViewPadding(top: 24)),
  ]) {
    testWidgets('plays through every slide at ${size.width}x${size.height}', (tester) async {
      final stats = (await tester.runAsync(
        () => seed(fics: 40, months: 12, words: 120000, engaged: true),
      ))!;
      tester.view
        ..physicalSize = size
        ..padding = insets
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var closed = false;
      final played = <int>[];

      await tester.pumpWidget(
        M3ETheme(
          data: Themes.m3e,
          autoTheming: true,
          child: Builder(
            builder: (context) => MaterialApp(
              theme: Theme.of(context),
              home: Scaffold(
                body: WrappedPlayer(
                  slides: deckFor(stats, years: [2026, 2024], onPlayYear: played.add),
                  onClose: () => closed = true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('2026'), findsOneWidget);

      for (final expected in [
        'words',
        'hours of reading',
        'Fics finished, by month',
        'When you turn the last page',
        'Your top tags',
        'Your OTP of 2026',
        'Your author of the year',
        'Longest and shortest, drawn to scale',
        "Some fics wait. Some don't.",
        'The critic',
        'Unfinished business',
        'Milestones unlocked in 2026',
        'That was',
      ]) {
        await tester.tapAt(Offset(size.width - 20, size.height / 2));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text(expected), findsOneWidget);
      }

      await tester.tap(find.text('2024'));
      await tester.tap(find.text('Replay 2026'));
      expect(played, [2024, 2026]);
      expect(find.text('That was'), findsOneWidget, reason: 'buttons do not advance the story');

      await tester.tapAt(Offset(20, size.height / 2));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Milestones unlocked in 2026'), findsOneWidget);

      await tester.tap(find.byIcon(M3EIcons.close));
      expect(closed, isTrue);
    });
  }
}
