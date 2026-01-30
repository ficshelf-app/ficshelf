class SearchCriteria {
  final String? query;
  final String? readStatus;
  final int? ratingMin;
  final DateTime? addedAtFrom;
  final DateTime? addedAtTo;

  const SearchCriteria({
    this.query,
    this.readStatus,
    this.ratingMin,
    this.addedAtFrom,
    this.addedAtTo,
  });

  bool get isEmpty =>
      query == null ||
      query!.isEmpty &&
          readStatus == null &&
          ratingMin == null &&
          addedAtFrom == null &&
          addedAtTo == null;

  SearchCriteria copyWith({
    String? query,
    String? readStatus,
    int? ratingMin,
    int? ratingMax,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
  }) {
    return SearchCriteria(
      query: query ?? this.query,
      readStatus: readStatus ?? this.readStatus,
      ratingMin: ratingMin ?? this.ratingMin,
      addedAtFrom: addedAtFrom ?? this.addedAtFrom,
      addedAtTo: addedAtTo ?? this.addedAtTo,
    );
  }

  @override
  String toString() {
    return 'SearchCriteria(query: $query, readStatus: $readStatus, ratingMin: $ratingMin, addedAtFrom: $addedAtFrom, addedAtTo: $addedAtTo)';
  }
}
