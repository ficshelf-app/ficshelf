import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_harness.dart';

void main() {
  late Database db;

  setUp(() => db = createInMemoryDatabase());
  tearDown(() => db.close());

  Future<Fic> finish(
    String title,
    DateTime finishedLocal, {
    String author = 'inkandembers',
    int words = 10000,
    DateTime? addedLocal,
    int? rating,
    String? review,
    String tags = '[]',
    String pairings = '[]',
    bool isDeleted = false,
  }) => db.ficsDao.createFic(
    createTestFicsCompanion(
      title: title,
      author: author,
      words: words,
      readStatus: .finished,
      rating: Value(rating),
      review: Value(review),
      tags: tags,
      pairings: pairings,
      addedAt: (addedLocal ?? finishedLocal.subtract(const Duration(days: 30))).toUtc(),
      finishedAt: Value(finishedLocal.toUtc()),
      isDeleted: isDeleted,
    ),
  );

  test('a heavy reader gets every stat for their year only', () async {
    await finish(
      'The Long Way Round',
      DateTime(2026, 3, 4, 23, 10),
      words: 400000,
      rating: 10,
      review: 'Wrecked me',
      tags: '["Slow Burn", "Hurt/Comfort"]',
      pairings: '["Draco Malfoy/Harry Potter"]',
      addedLocal: DateTime(2023, 3, 14),
    );
    await finish(
      'A Map of Small Hours',
      DateTime(2026, 3, 20, 23, 45),
      author: 'northernlights',
      words: 186000,
      rating: 7,
      tags: '["slow burn", "Fluff"]',
      pairings: '["Draco Malfoy/Harry Potter"]',
      addedLocal: DateTime(2026, 3, 20, 2, 45),
    );
    await finish(
      'Five Minutes',
      DateTime(2026, 8, 2),
      words: 900,
      rating: 4,
      tags: '["Slow-Burn"]',
      addedLocal: DateTime(2026, 8, 2),
    );
    await finish('Last Year', DateTime(2025, 12, 31, 12));
    await finish('Deleted', DateTime(2026, 5, 1, 12), isDeleted: true);
    await db.ficsDao.createFic(
      createTestFicsCompanion(
        title: 'Walked Away',
        readStatus: .abandoned,
        chapters: const Value(10),
        readChapter: const Value(4),
        modifiedAt: DateTime(2026, 6).toUtc(),
      ),
    );
    await db.ficsDao.createFic(
      createTestFicsCompanion(
        title: 'Still Updating',
        status: .ongoing,
        readStatus: .reading,
        chapters: const Value(12),
        readChapter: const Value(12),
      ),
    );
    await db.milestonesDao.insertUnlocks(['night_owl'], DateTime(2026, 2).toUtc());
    await db.milestonesDao.insertUnlocks(['fics_1'], DateTime(2025, 2).toUtc());

    final stats = await db.loadWrappedStats(2026);

    expect(stats.finished.map((f) => f.title), [
      'The Long Way Round',
      'A Map of Small Hours',
      'Five Minutes',
    ]);
    expect(stats.wordsRead, 586900);
    expect(stats.hoursRead, 39);
    expect(stats.finishedByMonth[2], 2);
    expect(stats.finishedByMonth[7], 1);
    expect(stats.finishedByHour[23], 2);
    expect(stats.finishedByHour[0], 0, reason: 'hand-picked dates land on midnight');
    expect(stats.topTags.first, (name: 'Slow Burn', fics: 3));
    expect(stats.topPairings.single, (name: 'Draco Malfoy/Harry Potter', fics: 2));
    expect(stats.authorOfYear?.name, 'inkandembers');
    expect(stats.authorOfYear?.words, 400900);
    expect(stats.longest?.title, 'The Long Way Round');
    expect(stats.shortest?.title, 'Five Minutes');
    expect(stats.waits.first.fic.title, 'A Map of Small Hours');
    expect(stats.waits.first.wait, const Duration(hours: 21));
    expect(stats.waits.last.fic.title, 'The Long Way Round');
    expect(stats.averageStars, 3.5);
    expect(stats.ratingsByStars, [0, 1, 0, 1, 1]);
    expect(stats.fiveStar.single.title, 'The Long Way Round');
    expect(stats.reviewCount, 1);
    expect(stats.abandoned.single.title, 'Walked Away');
    expect(stats.averageAbandonPoint, 0.4);
    expect(stats.caughtUpWips.single.title, 'Still Updating');
    expect(stats.unlocks.map((u) => u.milestoneId), ['night_owl']);
  });

  test('an empty year has no extremes, ratings or author', () async {
    final stats = await db.loadWrappedStats(2026);

    expect(stats.finished, isEmpty);
    expect(stats.wordsRead, 0);
    expect(stats.longest, isNull);
    expect(stats.authorOfYear, isNull);
    expect(stats.averageStars, isNull);
    expect(stats.averageAbandonPoint, isNull);
    expect(stats.topTags, isEmpty);
    expect(stats.waits, isEmpty);
  });

  test('wrapped years are those with five live finished fics, newest first', () async {
    for (final (year, count) in [(2024, 5), (2025, 4), (2026, 6)]) {
      for (var i = 0; i < count; i++) {
        await finish('$year #$i', DateTime(year, 3, 1, 12));
      }
    }
    await finish('Deleted', DateTime(2025, 3, 1, 12), isDeleted: true);

    expect(await db.wrappedYears(), [2026, 2024]);
  });

  test('ships match across FFN and AO3 spellings and skip platonic relationships', () async {
    final june = DateTime(2026, 6, 1, 21);
    await finish('AO3', june, pairings: '["Harry Potter/Ginny Weasley"]');
    await finish('AO3 again', june, pairings: '["Harry Potter/Ginny Weasley"]');
    await finish('FFN', june, pairings: '["Harry P./Ginny W."]');
    await finish('Reversed', june, pairings: '["Ginny Weasley/Harry Potter (background)"]');
    await finish(
      'Gen',
      june,
      pairings: '["Hermione Granger & Harry Potter", "Hermione Granger & Harry Potter"]',
    );
    await finish('Parents', june, pairings: '["James Potter/Lily Evans Potter"]');
    await finish('Next gen', june, pairings: '["James Sirius Potter/Lily Evans Potter"]');

    final stats = await db.loadWrappedStats(2026);

    expect(stats.topPairings.first, (name: 'Harry Potter/Ginny Weasley', fics: 4));
    expect(stats.topPairings.map((p) => p.name), isNot(contains(contains('&'))));
    expect(stats.topPairings, hasLength(3), reason: 'James Potter and James Sirius Potter differ');
    expect(
      stats.withPairing('Harry P./Ginny W.').map((f) => f.title),
      unorderedEquals(['AO3', 'AO3 again', 'FFN', 'Reversed']),
    );
  });
}
