import 'package:flutter/material.dart';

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
  });
}

class Milestone {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool Function(MilestoneStats) isUnlocked;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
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
    isUnlocked: (s) => s.finishedCount >= 100,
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
    isUnlocked: (s) => s.totalWordsRead >= 10000000,
  ),

  // ── Authors ────────────────────────────────────────────────────────────────
  Milestone(
    id: 'authors_10',
    title: 'Wide Horizons',
    description: 'Read fics by 10 different authors.',
    icon: Icons.people_outline,
    isUnlocked: (s) => s.uniqueAuthorsRead >= 10,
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
    id: 'first_review',
    title: 'The Reviewer',
    description: 'Wrote your first review.',
    icon: Icons.rate_review_outlined,
    isUnlocked: (s) => s.reviewedCount >= 1,
  ),
  Milestone(
    id: 'perfect_10',
    title: 'Five Stars',
    description: 'Gave a fic the highest possible rating.',
    icon: Icons.star_rounded,
    isUnlocked: (s) => s.topRatedCount >= 1,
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
    id: 'tracking_ongoing',
    title: 'In the Trenches',
    description: 'Currently reading an unfinished, ongoing fic.',
    icon: Icons.update,
    isUnlocked: (s) => s.ongoingReadingCount >= 1,
  ),
];
