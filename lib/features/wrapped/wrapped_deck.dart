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
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:material_ui/material_ui.dart';

const kWrappedMinimumFics = 5;

int? wrappedSeasonYear(DateTime now) => switch (now.month) {
  12 => now.year,
  1 => now.year - 1,
  _ => null,
};

List<WrappedSlide> buildWrappedDeck(
  WrappedStats stats, {
  required List<int> years,
  required ValueChanged<int> onPlayYear,
}) => [
  IntroSlide(year: stats.year, fics: stats.finished),
  WordsSlide(words: stats.wordsRead, ficCount: stats.finished.length),
  ?HoursSlide.from(stats.hoursRead),
  ?SeasonSlide.from(year: stats.year, byMonth: stats.finishedByMonth),
  ?ClockSlide.from(byHour: stats.finishedByHour, ficCount: stats.finished.length),
  ?TagsSlide.from(tags: stats.topTags, ficCount: stats.finished.length),
  ?ShipSlide.from(stats),
  ?AuthorSlide.from(stats),
  ?ExtremesSlide.from(longest: stats.longest, shortest: stats.shortest),
  ?PatienceSlide.from(stats.waits),
  ?CriticSlide.from(stats),
  ?UnfinishedSlide.from(stats),
  ?MilestonesSlide.from(year: stats.year, unlocks: stats.unlocks),
  ClosingSlide(
    year: stats.year,
    otherYears: [
      for (final year in years)
        if (year != stats.year) year,
    ],
    onPlayYear: onPlayYear,
  ),
];
