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
