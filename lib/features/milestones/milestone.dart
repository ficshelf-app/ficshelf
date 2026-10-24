import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestoneStats {
  const new({
    required this.totalFicCount,
    required this.finishedCount,
    required this.unreadCount,
    required this.abandonedCount,
    required this.totalWordsRead,
    required this.uniqueAuthorsRead,
    required this.finishedOver100kWords,
    required this.finishedOver500kWords,
    required this.finishedOver1mWords,
    required this.finishedOver50Chapters,
    required this.finishedOver100Chapters,
    required this.finishedOver200Chapters,
    required this.ratedCount,
    required this.topRatedCount,
    required this.reviewedCount,
    required this.finishedAo3Count,
    required this.finishedFfnCount,
    required this.ongoingReadingCount,
    required this.maxFicsPerDay,
    required this.finishedShortFics,
    required this.finishedSameDay,
    required this.maxFicsSameAuthor,
    required this.shelfCount,
    required this.finishedPastMidnight,
    required this.finishedEarlyMorning,
    required this.finishedOnWeekend,
    required this.finishedOnNewYear,
    required this.finishedOnValentines,
    required this.finishedOnHalloween,
    required this.finishedOnChristmas,
    required this.finishedOnNye,
    required this.finishedOnStPatricks,
    required this.finishedOnAprilFools,
  });
  final int totalFicCount;
  final int finishedCount;
  final int unreadCount;
  final int abandonedCount;
  final int totalWordsRead;
  final int uniqueAuthorsRead;
  final int finishedOver100kWords;
  final int finishedOver500kWords;
  final int finishedOver1mWords;
  final int finishedOver50Chapters;
  final int finishedOver100Chapters;
  final int finishedOver200Chapters;
  final int ratedCount;
  final int topRatedCount;
  final int reviewedCount;
  final int finishedAo3Count;
  final int finishedFfnCount;
  final int ongoingReadingCount;
  final int maxFicsPerDay;
  final int finishedShortFics;
  final int finishedSameDay;
  final int maxFicsSameAuthor;
  final int shelfCount;
  final int finishedPastMidnight;
  final int finishedEarlyMorning;
  final int finishedOnWeekend;
  final int finishedOnNewYear;
  final int finishedOnValentines;
  final int finishedOnHalloween;
  final int finishedOnChristmas;
  final int finishedOnNye;
  final int finishedOnStPatricks;
  final int finishedOnAprilFools;
}

class Milestone {
  const new({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    this.isHidden = false,
  });
  final String id;
  final String title;
  final String description;
  final IconData icon;

  /// When true and not yet unlocked, the milestone is shown as a mystery tile
  /// with its title and description hidden.
  final bool isHidden;
  final bool Function(MilestoneStats) isUnlocked;
}

final List<Milestone> kAllMilestones = [
  Milestone(
    id: 'fics_1',
    title: 'First Fiction',
    description: 'Added your first fic to the shelf.',
    icon: M3EIcons.auto_stories_outlined,
    isUnlocked: (s) => s.totalFicCount >= 1,
  ),
  Milestone(
    id: 'shelf_25',
    title: 'Respectable Shelf',
    description: '25 fics in your library.',
    icon: M3EIcons.shelves,
    isUnlocked: (s) => s.totalFicCount >= 25,
  ),
  Milestone(
    id: 'shelf_100',
    title: 'Triple Digits',
    description: '100 fics in your library.',
    icon: M3EIcons.library_books_outlined,
    isUnlocked: (s) => s.totalFicCount >= 100,
  ),
  Milestone(
    id: 'shelf_250',
    title: 'The Hoarder',
    description: '250 fics in your library.',
    icon: M3EIcons.inventory_2_outlined,
    isUnlocked: (s) => s.totalFicCount >= 250,
  ),
  Milestone(
    id: 'shelf_500',
    title: 'Completionist',
    description: '500 fics in your library.',
    icon: M3EIcons.museum_outlined,
    isHidden: true,
    isUnlocked: (s) => s.totalFicCount >= 500,
  ),

  Milestone(
    id: 'fics_10',
    title: 'Growing Library',
    description: 'Finished 10 fics.',
    icon: M3EIcons.local_library_outlined,
    isUnlocked: (s) => s.finishedCount >= 10,
  ),
  Milestone(
    id: 'fics_50',
    title: 'Devoted Reader',
    description: 'Finished 50 fics.',
    icon: M3EIcons.collections_bookmark_outlined,
    isUnlocked: (s) => s.finishedCount >= 50,
  ),
  Milestone(
    id: 'fics_100',
    title: 'Century Reader',
    description: 'Finished 100 fics.',
    icon: M3EIcons.workspace_premium_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedCount >= 100,
  ),
  Milestone(
    id: 'fics_500',
    title: 'The Archivist',
    description: 'Finished 500 fics. An extraordinary feat.',
    icon: M3EIcons.archive_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedCount >= 500,
  ),

  Milestone(
    id: 'words_100k',
    title: 'Wordsmith',
    description: 'Read over 100,000 words.',
    icon: M3EIcons.text_snippet_outlined,
    isUnlocked: (s) => s.totalWordsRead >= 100000,
  ),
  Milestone(
    id: 'words_1m',
    title: 'Million Words',
    description: 'Read over one million words.',
    icon: M3EIcons.bolt_outlined,
    isUnlocked: (s) => s.totalWordsRead >= 1000000,
  ),
  Milestone(
    id: 'words_10m',
    title: 'The Endless Reader',
    description: 'Read over ten million words.',
    icon: M3EIcons.whatshot_outlined,
    isHidden: true,
    isUnlocked: (s) => s.totalWordsRead >= 10000000,
  ),
  Milestone(
    id: 'words_100m',
    title: 'Words Without End',
    description: 'Read over one hundred million words.',
    icon: M3EIcons.all_inclusive,
    isHidden: true,
    isUnlocked: (s) => s.totalWordsRead >= 100000000,
  ),

  Milestone(
    id: 'authors_10',
    title: 'Wide Horizons',
    description: 'Read fics by 10 different authors.',
    icon: M3EIcons.people_outline,
    isUnlocked: (s) => s.uniqueAuthorsRead >= 10,
  ),
  Milestone(
    id: 'authors_50',
    title: 'Diverse Taste',
    description: 'Read fics by 50 different authors.',
    icon: M3EIcons.groups_outlined,
    isUnlocked: (s) => s.uniqueAuthorsRead >= 50,
  ),

  Milestone(
    id: 'epic_100k',
    title: 'The Long Haul',
    description: 'Finished a fic over 100,000 words.',
    icon: M3EIcons.menu_book_outlined,
    isUnlocked: (s) => s.finishedOver100kWords >= 1,
  ),
  Milestone(
    id: 'epic_500k',
    title: 'Novel-Length',
    description: 'Finished a fic over 500,000 words.',
    icon: M3EIcons.import_contacts_outlined,
    isUnlocked: (s) => s.finishedOver500kWords >= 1,
  ),
  Milestone(
    id: 'epic_1m',
    title: 'The One That Consumed You',
    description: 'Finished a fic over one million words.',
    icon: M3EIcons.auto_awesome_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOver1mWords >= 1,
  ),

  Milestone(
    id: 'chapters_50',
    title: 'Chapter Chaser',
    description: 'Finished a fic with 50 or more chapters.',
    icon: M3EIcons.format_list_numbered,
    isUnlocked: (s) => s.finishedOver50Chapters >= 1,
  ),
  Milestone(
    id: 'chapters_100',
    title: 'The Century',
    description: 'Finished a fic with 100 or more chapters.',
    icon: M3EIcons.looks_one_outlined,
    isUnlocked: (s) => s.finishedOver100Chapters >= 1,
  ),
  Milestone(
    id: 'chapters_200',
    title: 'The Long Series',
    description: 'Finished a fic with 200 or more chapters.',
    icon: M3EIcons.density_large,
    isHidden: true,
    isUnlocked: (s) => s.finishedOver200Chapters >= 1,
  ),

  Milestone(
    id: 'backlog_20',
    title: 'The Backlog is Real',
    description: 'Accumulated 20 or more unread fics.',
    icon: M3EIcons.inbox_outlined,
    isUnlocked: (s) => s.unreadCount >= 20,
  ),

  Milestone(
    id: 'platform_crosser',
    title: 'Cross-Platform Reader',
    description: 'Finished fics from both AO3 and FFN.',
    icon: M3EIcons.travel_explore,
    isUnlocked: (s) => s.finishedAo3Count >= 1 && s.finishedFfnCount >= 1,
  ),

  Milestone(
    id: 'first_rating',
    title: 'The Critic',
    description: 'Left your first rating on a fic.',
    icon: M3EIcons.star_outline,
    isUnlocked: (s) => s.ratedCount >= 1,
  ),
  Milestone(
    id: 'the_librarian',
    title: 'The Librarian',
    description: 'Rated 10 or more fics.',
    icon: M3EIcons.star_half_outlined,
    isUnlocked: (s) => s.ratedCount >= 10,
  ),
  Milestone(
    id: 'perfect_10',
    title: 'Five Stars',
    description: 'Gave a fic the highest possible rating.',
    icon: M3EIcons.star_rounded,
    isUnlocked: (s) => s.topRatedCount >= 1,
  ),
  Milestone(
    id: 'first_review',
    title: 'The Reviewer',
    description: 'Wrote your first review.',
    icon: M3EIcons.rate_review_outlined,
    isUnlocked: (s) => s.reviewedCount >= 1,
  ),
  Milestone(
    id: 'thoughtful',
    title: 'Thoughtful Reader',
    description: 'Wrote reviews on 5 or more fics.',
    icon: M3EIcons.edit_note_outlined,
    isUnlocked: (s) => s.reviewedCount >= 5,
  ),

  Milestone(
    id: 'first_abandon',
    title: "It Wasn't For Me",
    description: 'Abandoned a fic for the first time.',
    icon: M3EIcons.bookmark_remove_outlined,
    isUnlocked: (s) => s.abandonedCount >= 1,
  ),
  Milestone(
    id: 'binge_day',
    title: 'Binge Reader',
    description: 'Finished 3 fics in a single day.',
    icon: M3EIcons.coffee_outlined,
    isUnlocked: (s) => s.maxFicsPerDay >= 3,
  ),
  Milestone(
    id: 'binge_5',
    title: 'No Sleep Tonight',
    description: 'Finished 5 fics in a single day.',
    icon: M3EIcons.bedtime_outlined,
    isHidden: true,
    isUnlocked: (s) => s.maxFicsPerDay >= 5,
  ),
  Milestone(
    id: 'tracking_ongoing',
    title: 'In the Trenches',
    description: 'Currently reading an unfinished, ongoing fic.',
    icon: M3EIcons.update,
    isUnlocked: (s) => s.ongoingReadingCount >= 1,
  ),

  Milestone(
    id: 'short_story',
    title: 'Flash Reader',
    description: 'Finished a fic shorter than 5,000 words.',
    icon: M3EIcons.flash_on_outlined,
    isUnlocked: (s) => s.finishedShortFics >= 1,
  ),
  Milestone(
    id: 'speed_reader',
    title: 'One-Sitting Wonder',
    description: 'Added and finished a fic on the same day.',
    icon: M3EIcons.speed_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedSameDay >= 1,
  ),
  Milestone(
    id: 'faithful',
    title: 'Loyal Fan',
    description: 'Finished 3 or more fics by the same author.',
    icon: M3EIcons.favorite_outline,
    isUnlocked: (s) => s.maxFicsSameAuthor >= 3,
  ),
  Milestone(
    id: 'collector',
    title: 'The Organizer',
    description: 'Created 5 or more custom shelves.',
    icon: M3EIcons.category_outlined,
    isUnlocked: (s) => s.shelfCount >= 5,
  ),

  Milestone(
    id: 'night_owl',
    title: 'Night Owl',
    description: 'Finished a fic in the small hours of the night.',
    icon: M3EIcons.nightlight_round,
    isHidden: true,
    isUnlocked: (s) => s.finishedPastMidnight >= 1,
  ),
  Milestone(
    id: 'early_bird',
    title: 'Early Bird',
    description: 'Finished a fic before 8am.',
    icon: M3EIcons.wb_twilight_outlined,
    isUnlocked: (s) => s.finishedEarlyMorning >= 1,
  ),
  Milestone(
    id: 'weekend_warrior',
    title: 'Weekend Warrior',
    description: 'Finished a fic on a weekend.',
    icon: M3EIcons.weekend_outlined,
    isUnlocked: (s) => s.finishedOnWeekend >= 1,
  ),
  Milestone(
    id: 'new_years_reader',
    title: "New Year's Resolution",
    description: 'Finished a fic on January 1st.',
    icon: M3EIcons.celebration_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnNewYear >= 1,
  ),
  Milestone(
    id: 'valentines_reader',
    title: 'Love Letter',
    description: "Finished a fic on Valentine's Day.",
    icon: M3EIcons.favorite,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnValentines >= 1,
  ),

  Milestone(
    id: 'halloween_reader',
    title: 'Trick or Read',
    description: 'Finished a fic on Halloween.',
    icon: M3EIcons.nights_stay_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnHalloween >= 1,
  ),
  Milestone(
    id: 'christmas_reader',
    title: 'All I Want for Christmas',
    description: 'Finished a fic on Christmas Day.',
    icon: M3EIcons.card_giftcard_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnChristmas >= 1,
  ),
  Milestone(
    id: 'nye_reader',
    title: 'Last Chapter of the Year',
    description: "Finished a fic on New Year's Eve.",
    icon: M3EIcons.hourglass_bottom_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnNye >= 1,
  ),
  Milestone(
    id: 'st_patricks_reader',
    title: 'Luck of the Reader',
    description: "Finished a fic on St. Patrick's Day.",
    icon: M3EIcons.eco_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnStPatricks >= 1,
  ),
  Milestone(
    id: 'april_fools_reader',
    title: 'No Joke',
    description: "Finished a fic on April Fools' Day.",
    icon: M3EIcons.sentiment_very_satisfied_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnAprilFools >= 1,
  ),
];
