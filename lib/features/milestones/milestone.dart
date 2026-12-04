import 'package:material_ui/material_ui.dart';

const _liveFics = 'FROM fics WHERE is_deleted = 0';
const _finishedFics = "$_liveFics AND read_status = 'finished'";
const _localFinishedAt = "finished_at, 'unixepoch', 'localtime'";

final class MilestoneMetric {
  const new(this.key, this.sql);

  const new finishedOn({required int month, required int day})
    : key = 'finished_on_${month}_$day',
      sql =
          'SELECT COUNT(*) $_finishedFics AND finished_at IS NOT NULL '
          "AND CAST(strftime('%m', $_localFinishedAt) AS INTEGER) = $month "
          "AND CAST(strftime('%d', $_localFinishedAt) AS INTEGER) = $day";

  const new finishedAtHour(int from, int to)
    : key = 'finished_at_hour_${from}_$to',
      sql =
          'SELECT COUNT(*) $_finishedFics AND finished_at IS NOT NULL '
          "AND CAST(strftime('%H', $_localFinishedAt) AS INTEGER) BETWEEN $from AND $to";

  final String key;
  final String sql;

  static const totalFicCount = MilestoneMetric('total_fic_count', 'SELECT COUNT(*) $_liveFics');
  static const finishedCount = MilestoneMetric('finished_count', 'SELECT COUNT(*) $_finishedFics');
  static const unreadCount = MilestoneMetric(
    'unread_count',
    "SELECT COUNT(*) $_liveFics AND read_status = 'unread'",
  );
  static const abandonedCount = MilestoneMetric(
    'abandoned_count',
    "SELECT COUNT(*) $_liveFics AND read_status = 'abandoned'",
  );
  static const totalWordsRead = MilestoneMetric(
    'total_words_read',
    'SELECT COALESCE(SUM(words), 0) $_finishedFics',
  );
  static const uniqueAuthorsRead = MilestoneMetric(
    'unique_authors_read',
    'SELECT COUNT(DISTINCT author) $_finishedFics',
  );
  static const finishedOver100kWords = MilestoneMetric(
    'finished_over_100k_words',
    'SELECT COUNT(*) $_finishedFics AND words >= 100000',
  );
  static const finishedOver500kWords = MilestoneMetric(
    'finished_over_500k_words',
    'SELECT COUNT(*) $_finishedFics AND words >= 500000',
  );
  static const finishedOver1mWords = MilestoneMetric(
    'finished_over_1m_words',
    'SELECT COUNT(*) $_finishedFics AND words >= 1000000',
  );
  static const finishedOver50Chapters = MilestoneMetric(
    'finished_over_50_chapters',
    'SELECT COUNT(*) $_finishedFics AND chapters >= 50',
  );
  static const finishedOver100Chapters = MilestoneMetric(
    'finished_over_100_chapters',
    'SELECT COUNT(*) $_finishedFics AND chapters >= 100',
  );
  static const finishedOver200Chapters = MilestoneMetric(
    'finished_over_200_chapters',
    'SELECT COUNT(*) $_finishedFics AND chapters >= 200',
  );
  static const ratedCount = MilestoneMetric(
    'rated_count',
    'SELECT COUNT(*) $_liveFics AND rating IS NOT NULL',
  );
  static const topRatedCount = MilestoneMetric(
    'top_rated_count',
    'SELECT COUNT(*) $_liveFics AND rating = 10',
  );
  static const reviewedCount = MilestoneMetric(
    'reviewed_count',
    "SELECT COUNT(*) $_liveFics AND review IS NOT NULL AND review != ''",
  );
  static const finishedPlatformCount = MilestoneMetric(
    'finished_platform_count',
    "SELECT (EXISTS (SELECT 1 $_finishedFics AND source LIKE '%archiveofourown.org%')) "
        "+ (EXISTS (SELECT 1 $_finishedFics AND source LIKE '%fanfiction.net%'))",
  );
  static const finishedOngoingCount = MilestoneMetric(
    'finished_ongoing_count',
    "SELECT COUNT(*) $_finishedFics AND status = 'ongoing'",
  );
  static const maxFicsPerDay = MilestoneMetric(
    'max_fics_per_day',
    'SELECT COALESCE(MAX(daily_count), 0) FROM '
        '(SELECT COUNT(*) AS daily_count $_finishedFics AND finished_at IS NOT NULL '
        'GROUP BY DATE($_localFinishedAt))',
  );
  static const finishedShortFics = MilestoneMetric(
    'finished_short_fics',
    'SELECT COUNT(*) $_finishedFics AND words < 5000',
  );
  static const finishedSameDay = MilestoneMetric(
    'finished_same_day',
    'SELECT COUNT(*) $_finishedFics AND finished_at IS NOT NULL '
        "AND DATE($_localFinishedAt) = DATE(added_at, 'unixepoch', 'localtime')",
  );
  static const maxFicsSameAuthor = MilestoneMetric(
    'max_fics_same_author',
    'SELECT COALESCE(MAX(author_count), 0) FROM '
        '(SELECT COUNT(*) AS author_count $_finishedFics GROUP BY author)',
  );
  static const shelfCount = MilestoneMetric(
    'shelf_count',
    'SELECT COUNT(*) FROM shelves WHERE is_deleted = 0',
  );
  static const finishedOnWeekend = MilestoneMetric(
    'finished_on_weekend',
    'SELECT COUNT(*) $_finishedFics AND finished_at IS NOT NULL '
        "AND strftime('%w', $_localFinishedAt) IN ('0', '6')",
  );
  static const finishedEpicInADay = MilestoneMetric(
    'finished_epic_in_a_day',
    'SELECT COUNT(*) $_finishedFics AND words >= 100000 '
        'AND finished_at IS NOT NULL AND (finished_at - added_at) BETWEEN 0 AND 86400',
  );
  static const maxTagsOnFic = MilestoneMetric(
    'max_tags_on_fic',
    'SELECT COALESCE(MAX(json_array_length(tags)), 0) $_liveFics AND json_valid(tags)',
  );
  static const backlogResurrection = MilestoneMetric(
    'backlog_resurrection',
    'SELECT COUNT(*) $_finishedFics AND finished_at IS NOT NULL '
        'AND (finished_at - added_at) >= 15552000',
  );
  static const abandonedReviewedCount = MilestoneMetric(
    'abandoned_reviewed_count',
    "SELECT COUNT(*) $_liveFics AND read_status = 'abandoned' "
        "AND review IS NOT NULL AND review != ''",
  );
  static const fullSpectrum = MilestoneMetric(
    'full_spectrum',
    "SELECT (EXISTS (SELECT 1 $_liveFics AND read_status = 'unread')) "
        "+ (EXISTS (SELECT 1 $_liveFics AND read_status = 'reading')) "
        "+ (EXISTS (SELECT 1 $_liveFics AND read_status = 'finished')) "
        "+ (EXISTS (SELECT 1 $_liveFics AND read_status = 'abandoned'))",
  );
  static const topRatedEpicCount = MilestoneMetric(
    'top_rated_epic_count',
    'SELECT COUNT(*) $_finishedFics AND words >= 250000 AND rating = 10',
  );
}

typedef MilestoneProgress = ({int unlocked, int total, int unseen});

extension type MilestoneStats(Map<String, int> _values) {
  int operator [](MilestoneMetric metric) => _values[metric.key] ?? 0;
}

class Milestone {
  const new({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.target,
    this.metric,
    this.isHidden = false,
  });
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final MilestoneMetric? metric;
  final int target;
  final bool isHidden;

  bool isUnlocked(MilestoneStats stats) => metric != null && stats[metric!] >= target;

  double progress(MilestoneStats stats) =>
      metric == null ? 0 : (stats[metric!] / target).clamp(0, 1);
}
