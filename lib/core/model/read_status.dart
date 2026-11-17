enum ReadStatus {
  all('all', 'All'),
  unread('unread', 'Unread'),
  reading('reading', 'Reading'),
  finished('finished', 'Finished'),
  abandoned('abandoned', 'Abandoned');

  new(this.value, this.label);

  final String value;
  final String label;

  static ReadStatus fromValue(String? value) {
    return ReadStatus.values.firstWhere((e) => e.value == value, orElse: () => .all);
  }

  @override
  String toString() => value;
}
