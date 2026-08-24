import 'package:material_ui/material_ui.dart';

class MilestoneStats {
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
  // New fields
  final int finishedShortFics;
  final int finishedSameDay;
  final int maxFicsSameAuthor;
  final int shelfCount;
  // Time-based
  final int finishedPastMidnight;
  final int finishedEarlyMorning;
  final int finishedOnWeekend;
  final int finishedOnNewYear;
  final int finishedOnValentines;
  // Holidays
  final int finishedOnHalloween;
  final int finishedOnChristmas;
  final int finishedOnNye;
  final int finishedOnStPatricks;
  final int finishedOnAprilFools;

  const MilestoneStats({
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
}

class Milestone {
  final String id;
  final String title;
  final String description;
  final IconData icon;

  /// When true and not yet unlocked, the milestone is shown as a mystery tile
  /// with its title and description hidden.
  final bool isHidden;
  final bool Function(MilestoneStats) isUnlocked;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.isHidden = false,
    required this.isUnlocked,
  });
}

final List<Milestone> kAllMilestones = [
  // ── Library size ────────────────────────────────────────────────────────────
  Milestone(
    id: 'fics_1',
    title: 'First Fiction',
    description: 'Added your first fic to the shelf.',
    icon: Icons.auto_stories_outlined,
    isUnlocked: (s) => s.totalFicCount >= 1,
  ),
  Milestone(
    id: 'shelf_25',
    title: 'Respectable Shelf',
    description: '25 fics in your library.',
    icon: Icons.shelves,
    isUnlocked: (s) => s.totalFicCount >= 25,
  ),
  Milestone(
    id: 'shelf_100',
    title: 'Triple Digits',
    description: '100 fics in your library.',
    icon: Icons.library_books_outlined,
    isUnlocked: (s) => s.totalFicCount >= 100,
  ),
  Milestone(
    id: 'shelf_250',
    title: 'The Hoarder',
    description: '250 fics in your library.',
    icon: Icons.inventory_2_outlined,
    isUnlocked: (s) => s.totalFicCount >= 250,
  ),
  Milestone(
    id: 'shelf_500',
    title: 'Completionist',
    description: '500 fics in your library.',
    icon: Icons.museum_outlined,
    isHidden: true,
    isUnlocked: (s) => s.totalFicCount >= 500,
  ),

  // ── Fics finished ──────────────────────────────────────────────────────────
  Milestone(
    id: 'fics_10',
    title: 'Growing Library',
    description: 'Finished 10 fics.',
    icon: Icons.local_library_outlined,
    isUnlocked: (s) => s.finishedCount >= 10,
  ),
  Milestone(
    id: 'fics_50',
    title: 'Devoted Reader',
    description: 'Finished 50 fics.',
    icon: Icons.collections_bookmark_outlined,
    isUnlocked: (s) => s.finishedCount >= 50,
  ),
  Milestone(
    id: 'fics_100',
    title: 'Century Reader',
    description: 'Finished 100 fics.',
    icon: Icons.workspace_premium_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedCount >= 100,
  ),
  Milestone(
    id: 'fics_500',
    title: 'The Archivist',
    description: 'Finished 500 fics. An extraordinary feat.',
    icon: Icons.archive_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedCount >= 500,
  ),

  // ── Words read ─────────────────────────────────────────────────────────────
  Milestone(
    id: 'words_100k',
    title: 'Wordsmith',
    description: 'Read over 100,000 words.',
    icon: Icons.text_snippet_outlined,
    isUnlocked: (s) => s.totalWordsRead >= 100000,
  ),
  Milestone(
    id: 'words_1m',
    title: 'Million Words',
    description: 'Read over one million words.',
    icon: Icons.bolt_outlined,
    isUnlocked: (s) => s.totalWordsRead >= 1000000,
  ),
  Milestone(
    id: 'words_10m',
    title: 'The Endless Reader',
    description: 'Read over ten million words.',
    icon: Icons.whatshot_outlined,
    isHidden: true,
    isUnlocked: (s) => s.totalWordsRead >= 10000000,
  ),
  Milestone(
    id: 'words_100m',
    title: 'Words Without End',
    description: 'Read over one hundred million words.',
    icon: Icons.all_inclusive,
    isHidden: true,
    isUnlocked: (s) => s.totalWordsRead >= 100000000,
  ),

  // ── Authors ────────────────────────────────────────────────────────────────
  Milestone(
    id: 'authors_10',
    title: 'Wide Horizons',
    description: 'Read fics by 10 different authors.',
    icon: Icons.people_outline,
    isUnlocked: (s) => s.uniqueAuthorsRead >= 10,
  ),
  Milestone(
    id: 'authors_50',
    title: 'Diverse Taste',
    description: 'Read fics by 50 different authors.',
    icon: Icons.groups_outlined,
    isUnlocked: (s) => s.uniqueAuthorsRead >= 50,
  ),

  // ── Epic reads (single fic word count) ────────────────────────────────────
  Milestone(
    id: 'epic_100k',
    title: 'The Long Haul',
    description: 'Finished a fic over 100,000 words.',
    icon: Icons.menu_book_outlined,
    isUnlocked: (s) => s.finishedOver100kWords >= 1,
  ),
  Milestone(
    id: 'epic_500k',
    title: 'Novel-Length',
    description: 'Finished a fic over 500,000 words.',
    icon: Icons.import_contacts_outlined,
    isUnlocked: (s) => s.finishedOver500kWords >= 1,
  ),
  Milestone(
    id: 'epic_1m',
    title: 'The One That Consumed You',
    description: 'Finished a fic over one million words.',
    icon: Icons.auto_awesome_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOver1mWords >= 1,
  ),

  // ── Chapter milestones (single fic) ───────────────────────────────────────
  Milestone(
    id: 'chapters_50',
    title: 'Chapter Chaser',
    description: 'Finished a fic with 50 or more chapters.',
    icon: Icons.format_list_numbered,
    isUnlocked: (s) => s.finishedOver50Chapters >= 1,
  ),
  Milestone(
    id: 'chapters_100',
    title: 'The Century',
    description: 'Finished a fic with 100 or more chapters.',
    icon: Icons.looks_one_outlined,
    isUnlocked: (s) => s.finishedOver100Chapters >= 1,
  ),
  Milestone(
    id: 'chapters_200',
    title: 'The Long Series',
    description: 'Finished a fic with 200 or more chapters.',
    icon: Icons.density_large,
    isHidden: true,
    isUnlocked: (s) => s.finishedOver200Chapters >= 1,
  ),

  // ── Backlog ────────────────────────────────────────────────────────────────
  Milestone(
    id: 'backlog_20',
    title: 'The Backlog is Real',
    description: 'Accumulated 20 or more unread fics.',
    icon: Icons.inbox_outlined,
    isUnlocked: (s) => s.unreadCount >= 20,
  ),

  // ── Platform explorer ──────────────────────────────────────────────────────
  Milestone(
    id: 'platform_crosser',
    title: 'Cross-Platform Reader',
    description: 'Finished fics from both AO3 and FFN.',
    icon: Icons.travel_explore,
    isUnlocked: (s) => s.finishedAo3Count >= 1 && s.finishedFfnCount >= 1,
  ),

  // ── Engagement ────────────────────────────────────────────────────────────
  Milestone(
    id: 'first_rating',
    title: 'The Critic',
    description: 'Left your first rating on a fic.',
    icon: Icons.star_outline,
    isUnlocked: (s) => s.ratedCount >= 1,
  ),
  Milestone(
    id: 'the_librarian',
    title: 'The Librarian',
    description: 'Rated 10 or more fics.',
    icon: Icons.star_half_outlined,
    isUnlocked: (s) => s.ratedCount >= 10,
  ),
  Milestone(
    id: 'perfect_10',
    title: 'Five Stars',
    description: 'Gave a fic the highest possible rating.',
    icon: Icons.star_rounded,
    isUnlocked: (s) => s.topRatedCount >= 1,
  ),
  Milestone(
    id: 'first_review',
    title: 'The Reviewer',
    description: 'Wrote your first review.',
    icon: Icons.rate_review_outlined,
    isUnlocked: (s) => s.reviewedCount >= 1,
  ),
  Milestone(
    id: 'thoughtful',
    title: 'Thoughtful Reader',
    description: 'Wrote reviews on 5 or more fics.',
    icon: Icons.edit_note_outlined,
    isUnlocked: (s) => s.reviewedCount >= 5,
  ),

  // ── Behavior ──────────────────────────────────────────────────────────────
  Milestone(
    id: 'first_abandon',
    title: "It Wasn't For Me",
    description: 'Abandoned a fic for the first time.',
    icon: Icons.bookmark_remove_outlined,
    isUnlocked: (s) => s.abandonedCount >= 1,
  ),
  Milestone(
    id: 'binge_day',
    title: 'Binge Reader',
    description: 'Finished 3 fics in a single day.',
    icon: Icons.coffee_outlined,
    isUnlocked: (s) => s.maxFicsPerDay >= 3,
  ),
  Milestone(
    id: 'binge_5',
    title: 'No Sleep Tonight',
    description: 'Finished 5 fics in a single day.',
    icon: Icons.bedtime_outlined,
    isHidden: true,
    isUnlocked: (s) => s.maxFicsPerDay >= 5,
  ),
  Milestone(
    id: 'tracking_ongoing',
    title: 'In the Trenches',
    description: 'Currently reading an unfinished, ongoing fic.',
    icon: Icons.update,
    isUnlocked: (s) => s.ongoingReadingCount >= 1,
  ),

  // ── New: Reading style ─────────────────────────────────────────────────────
  Milestone(
    id: 'short_story',
    title: 'Flash Reader',
    description: 'Finished a fic shorter than 5,000 words.',
    icon: Icons.flash_on_outlined,
    isUnlocked: (s) => s.finishedShortFics >= 1,
  ),
  Milestone(
    id: 'speed_reader',
    title: 'One-Sitting Wonder',
    description: 'Added and finished a fic on the same day.',
    icon: Icons.speed_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedSameDay >= 1,
  ),
  Milestone(
    id: 'faithful',
    title: 'Loyal Fan',
    description: 'Finished 3 or more fics by the same author.',
    icon: Icons.favorite_outline,
    isUnlocked: (s) => s.maxFicsSameAuthor >= 3,
  ),
  Milestone(
    id: 'collector',
    title: 'The Organizer',
    description: 'Created 5 or more custom shelves.',
    icon: Icons.category_outlined,
    isUnlocked: (s) => s.shelfCount >= 5,
  ),

  // ── Time-based ────────────────────────────────────────────────────────────
  Milestone(
    id: 'night_owl',
    title: 'Night Owl',
    description: 'Finished a fic in the small hours of the night.',
    icon: Icons.nightlight_round,
    isHidden: true,
    isUnlocked: (s) => s.finishedPastMidnight >= 1,
  ),
  Milestone(
    id: 'early_bird',
    title: 'Early Bird',
    description: 'Finished a fic before 8am.',
    icon: Icons.wb_twilight_outlined,
    isUnlocked: (s) => s.finishedEarlyMorning >= 1,
  ),
  Milestone(
    id: 'weekend_warrior',
    title: 'Weekend Warrior',
    description: 'Finished a fic on a weekend.',
    icon: Icons.weekend_outlined,
    isUnlocked: (s) => s.finishedOnWeekend >= 1,
  ),
  Milestone(
    id: 'new_years_reader',
    title: "New Year's Resolution",
    description: 'Finished a fic on January 1st.',
    icon: Icons.celebration_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnNewYear >= 1,
  ),
  Milestone(
    id: 'valentines_reader',
    title: 'Love Letter',
    description: "Finished a fic on Valentine's Day.",
    icon: Icons.favorite,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnValentines >= 1,
  ),

  // ── Holidays ──────────────────────────────────────────────────────────────
  Milestone(
    id: 'halloween_reader',
    title: 'Trick or Read',
    description: 'Finished a fic on Halloween.',
    icon: Icons.nights_stay_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnHalloween >= 1,
  ),
  Milestone(
    id: 'christmas_reader',
    title: 'All I Want for Christmas',
    description: 'Finished a fic on Christmas Day.',
    icon: Icons.card_giftcard_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnChristmas >= 1,
  ),
  Milestone(
    id: 'nye_reader',
    title: 'Last Chapter of the Year',
    description: "Finished a fic on New Year's Eve.",
    icon: Icons.hourglass_bottom_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnNye >= 1,
  ),
  Milestone(
    id: 'st_patricks_reader',
    title: 'Luck of the Reader',
    description: "Finished a fic on St. Patrick's Day.",
    icon: Icons.eco_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnStPatricks >= 1,
  ),
  Milestone(
    id: 'april_fools_reader',
    title: 'No Joke',
    description: "Finished a fic on April Fools' Day.",
    icon: Icons.sentiment_very_satisfied_outlined,
    isHidden: true,
    isUnlocked: (s) => s.finishedOnAprilFools >= 1,
  ),
];
