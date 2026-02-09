class SearchCriteria {
  final String? query;
  final String? readStatus;
  final int? ratingMin;
  final DateTime? addedAtFrom;
  final DateTime? addedAtTo;
  final String? shelfId;

  const SearchCriteria({
    this.query,
    this.readStatus,
    this.ratingMin,
    this.addedAtFrom,
    this.addedAtTo,
    this.shelfId,
  });

  bool get isEmpty =>
      query == null ||
      query!.isEmpty &&
          readStatus == null &&
          ratingMin == null &&
          addedAtFrom == null &&
          addedAtTo == null &&
          shelfId == null;

  SearchCriteria copyWith({
    String? query,
    String? readStatus,
    int? ratingMin,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
    String? shelfId,
  }) {
    return SearchCriteria(
      query: query ?? this.query,
      readStatus: readStatus ?? this.readStatus,
      ratingMin: ratingMin ?? this.ratingMin,
      addedAtFrom: addedAtFrom ?? this.addedAtFrom,
      addedAtTo: addedAtTo ?? this.addedAtTo,
      shelfId: shelfId ?? this.shelfId,
    );
  }

  @override
  String toString() {
    return 'SearchCriteria(query: $query, readStatus: $readStatus, ratingMin: $ratingMin, addedAtFrom: $addedAtFrom, addedAtTo: $addedAtTo, shelfId: $shelfId)';
  }
}
