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
