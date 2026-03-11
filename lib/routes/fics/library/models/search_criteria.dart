class SearchCriteria {
  final String? query;
  final String? readStatus;
  final String? ficStatus;
  final int? ratingMin;
  final DateTime? addedAtFrom;
  final DateTime? addedAtTo;
  final String? shelfId;
  final int? wordsMin;
  final int? wordsMax;

  const SearchCriteria({
    this.query,
    this.readStatus,
    this.ficStatus,
    this.ratingMin,
    this.addedAtFrom,
    this.addedAtTo,
    this.shelfId,
    this.wordsMin,
    this.wordsMax,
  });

  bool get isEmpty =>
      (query == null || query!.isEmpty) &&
      readStatus == null &&
      ficStatus == null &&
      ratingMin == null &&
      addedAtFrom == null &&
      addedAtTo == null &&
      shelfId == null &&
      wordsMin == null &&
      wordsMax == null;

  SearchCriteria copyWith({
    String? query,
    String? readStatus,
    String? ficStatus,
    int? ratingMin,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
    String? shelfId,
    int? wordsMin,
    int? wordsMax,
  }) {
    return SearchCriteria(
      query: query ?? this.query,
      readStatus: readStatus ?? this.readStatus,
      ficStatus: ficStatus ?? this.ficStatus,
      ratingMin: ratingMin ?? this.ratingMin,
      addedAtFrom: addedAtFrom ?? this.addedAtFrom,
      addedAtTo: addedAtTo ?? this.addedAtTo,
      shelfId: shelfId ?? this.shelfId,
      wordsMin: wordsMin ?? this.wordsMin,
      wordsMax: wordsMax ?? this.wordsMax,
    );
  }

  @override
  String toString() {
    return 'SearchCriteria(query: $query, readStatus: $readStatus, ficStatus: $ficStatus, ratingMin: $ratingMin, addedAtFrom: $addedAtFrom, addedAtTo: $addedAtTo, shelfId: $shelfId, wordsMin: $wordsMin, wordsMax: $wordsMax)';
  }
}
