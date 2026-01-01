enum ReadStatus {
  all('all', 'All'),
  unread('unread', 'Unread'),
  reading('reading', 'Reading'),
  finished('finished', 'Finished'),
  abandoned('abandoned', 'Abandoned');

  final String value;
  final String label;
  const ReadStatus(this.value, this.label);

  static ReadStatus fromValue(String? value) {
    return ReadStatus.values.firstWhere((e) => e.value == value, orElse: () => .all);
  }

  @override
  String toString() => value;
}

enum FicStatus {
  ongoing('ongoing', 'Ongoing'),
  complete('complete', 'Completed');

  final String value;
  final String label;
  const FicStatus(this.value, this.label);

  static FicStatus fromValue(String? value) {
    return FicStatus.values.firstWhere((e) => e.value == value, orElse: () => .complete);
  }

  @override
  String toString() => value;
}

enum SortField {
  addedAt('added_at', 'Date Added'),
  finishedAt('finished_at', 'Date Finished'),
  title('title', 'Title'),
  author('author', 'Author'),
  words('words', 'Word Count'),
  rating('rating', 'Rating');

  final String value;
  final String label;
  const SortField(this.value, this.label);

  static SortField fromValue(String? value) {
    return SortField.values.firstWhere((e) => e.value == value, orElse: () => .addedAt);
  }

  @override
  String toString() => value;
}

enum DateFilterPreset {
  all('all', 'All Time'),
  month('month', 'This Month'),
  year('year', 'This Year'),
  lastMonth('lastMonth', 'Last Month'),
  lastYear('lastYear', 'Last Year'),
  custom('custom', 'Custom');

  final String value;
  final String label;
  const DateFilterPreset(this.value, this.label);

  static DateFilterPreset fromValue(String? value) {
    return DateFilterPreset.values.firstWhere((e) => e.value == value, orElse: () => .all);
  }

  @override
  String toString() => value;
}
