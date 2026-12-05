import 'package:ficshelf/core/database/database.dart';

typedef Ranked = ({String name, int fics});
typedef Wait = ({Fic fic, Duration wait});
typedef AuthorOfYear = ({String name, List<Fic> fics, int words});

const _wordsPerMinute = 250;
const _fastestPlausibleWordsPerMinute = 600;

final _nonAlphanumeric = RegExp(r'[^\p{L}\p{N}]', unicode: true);

String _tagKey(String tag) => tag.toLowerCase().replaceAll(_nonAlphanumeric, '');

final _nameQualifier = RegExp(r'\s*[(|].*$');
final _nameBreak = RegExp(r'[\s.]+');

String _bareName(String name) => name.replaceFirst(_nameQualifier, '');

/// FFN shortens surnames ("Harry P."), AO3 spells them out ("Harry Potter"):
/// both become "harry p".
String _personKey(String name) {
  final words = _bareName(name).toLowerCase().split(_nameBreak).where((w) => w.isNotEmpty);
  return [?words.firstOrNull, for (final word in words.skip(1)) word[0]].join(' ');
}

String _pairingKey(String pairing) =>
    (pairing.split('/').map(_personKey).toList()..sort()).join('/');

int _spelledOutLength(String pairing) => pairing.split('/').map(_bareName).join('/').length;

bool _isRomantic(String pairing) => pairing.contains('/');

final class WrappedStats {
  new({
    required this.year,
    required this.finished,
    this.abandoned = const [],
    this.caughtUpWips = const [],
    this.unlocks = const [],
  });

  final int year;
  final List<Fic> finished;
  final List<Fic> abandoned;
  final List<Fic> caughtUpWips;
  final List<MilestoneUnlock> unlocks;

  late final int wordsRead = _sum(finished.map((f) => f.words));

  int get hoursRead => (wordsRead / _wordsPerMinute / 60).round();

  late final List<int> finishedByMonth = _histogram(12, _finishTimes.map((t) => t.month - 1));

  late final List<int> finishedByHour = _histogram(
    24,
    _finishTimes.where(_wasRecordedLive).map((t) => t.hour),
  );

  late final List<Ranked> topTags = _rank(finished.map((f) => f.tagList));

  late final List<Ranked> topPairings = _rank(
    finished.map((f) => f.pairingList.where(_isRomantic)),
    keyOf: _pairingKey,
    fullness: _spelledOutLength,
  );

  List<Fic> withPairing(String pairing) => [
    for (final fic in finished)
      if (fic.pairingList.any((p) => _isRomantic(p) && _pairingKey(p) == _pairingKey(pairing))) fic,
  ];

  late final AuthorOfYear? authorOfYear = _authorOfYear();

  Fic? get longest => _extreme((a, b) => a.words >= b.words);

  Fic? get shortest => _extreme((a, b) => a.words <= b.words);

  late final List<Wait> waits = [
    for (final fic in finished)
      if (fic.finishedAt!.difference(fic.addedAt) case final wait when _isPlausible(fic, wait))
        (fic: fic, wait: wait),
  ]..sort((a, b) => a.wait.compareTo(b.wait));

  late final List<Fic> rated = [
    for (final fic in finished)
      if (fic.rating != null && fic.rating! > 0) fic,
  ];

  double? get averageStars =>
      rated.isEmpty ? null : _sum(rated.map((f) => f.rating!)) / rated.length / 2;

  List<int> get ratingsByStars => _histogram(5, rated.map((f) => (f.rating! / 2).ceil() - 1));

  List<Fic> get fiveStar => [
    for (final fic in rated)
      if (fic.rating == 10) fic,
  ];

  int get reviewCount => finished.where((f) => f.review?.trim().isNotEmpty ?? false).length;

  double? get averageAbandonPoint {
    final points = [
      for (final fic in abandoned)
        if ((fic.chapters ?? 0) > 0 && fic.readChapter != null)
          (fic.readChapter! / fic.chapters!).clamp(0.0, 1.0),
    ];
    return points.isEmpty ? null : points.reduce((a, b) => a + b) / points.length;
  }

  Iterable<DateTime> get _finishTimes => finished.map((f) => f.finishedAt!.toLocal());

  static bool _wasRecordedLive(DateTime local) =>
      local.hour != 0 || local.minute != 0 || local.second != 0;

  static bool _isPlausible(Fic fic, Duration wait) =>
      wait.inMinutes > 0 && fic.words / wait.inMinutes <= _fastestPlausibleWordsPerMinute;

  Fic? _extreme(bool Function(Fic a, Fic b) keepFirst) =>
      finished.isEmpty ? null : finished.reduce((a, b) => keepFirst(a, b) ? a : b);

  AuthorOfYear? _authorOfYear() {
    final byAuthor = <String, List<Fic>>{};
    for (final fic in finished) {
      byAuthor.putIfAbsent(fic.author, () => []).add(fic);
    }
    final ranked = [
      for (final MapEntry(key: name, value: fics) in byAuthor.entries)
        (name: name, fics: fics, words: _sum(fics.map((f) => f.words))),
    ]..sort((a, b) => b.words.compareTo(a.words));
    return ranked.firstOrNull;
  }

  static int _sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

  static List<int> _histogram(int buckets, Iterable<int> indices) {
    final counts = List.filled(buckets, 0);
    for (final i in indices) {
      counts[i]++;
    }
    return counts;
  }

  static List<Ranked> _rank(
    Iterable<Iterable<String>> perFic, {
    String Function(String) keyOf = _tagKey,
    int Function(String spelling)? fullness,
  }) {
    final ficCounts = <String, int>{};
    final spellings = <String, Map<String, int>>{};
    for (final names in perFic) {
      final byKey = {for (final name in names) keyOf(name): name.trim()}..remove('');
      for (final MapEntry(:key, value: spelling) in byKey.entries) {
        ficCounts.update(key, (n) => n + 1, ifAbsent: () => 1);
        spellings.putIfAbsent(key, () => {}).update(spelling, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    int compare(MapEntry<String, int> a, MapEntry<String, int> b) =>
        switch (fullness == null ? 0 : fullness(a.key).compareTo(fullness(b.key))) {
          0 => a.value.compareTo(b.value),
          final byLength => byLength,
        };
    String best(String key) =>
        spellings[key]!.entries.reduce((a, b) => compare(b, a) > 0 ? b : a).key;
    return [
      for (final MapEntry(:key, value: fics) in ficCounts.entries) (name: best(key), fics: fics),
    ]..sort(
      (a, b) => switch (b.fics.compareTo(a.fics)) {
        0 => a.name.compareTo(b.name),
        final byCount => byCount,
      },
    );
  }
}
