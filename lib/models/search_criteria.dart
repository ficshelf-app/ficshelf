class SearchCriteria {
  final List<String> titleQueries;
  final List<String> authorQueries;
  final List<String> descriptionQueries;
  final List<String> reviewQueries;
  final List<String> tagQueries;
  final List<String> untaggedQueries;
  final String? readStatus;
  final int? ratingMin;
  final int? ratingMax;
  final DateTime? addedAtFrom;
  final DateTime? addedAtTo;

  const SearchCriteria({
    this.titleQueries = const [],
    this.authorQueries = const [],
    this.descriptionQueries = const [],
    this.reviewQueries = const [],
    this.tagQueries = const [],
    this.untaggedQueries = const [],
    this.readStatus,
    this.ratingMin,
    this.ratingMax,
    this.addedAtFrom,
    this.addedAtTo,
  });

  bool get isEmpty =>
      titleQueries.isEmpty &&
      authorQueries.isEmpty &&
      descriptionQueries.isEmpty &&
      reviewQueries.isEmpty &&
      tagQueries.isEmpty &&
      untaggedQueries.isEmpty &&
      readStatus == null &&
      ratingMin == null &&
      ratingMax == null &&
      addedAtFrom == null &&
      addedAtTo == null;

  SearchCriteria copyWith({
    List<String>? titleQueries,
    List<String>? authorQueries,
    List<String>? descriptionQueries,
    List<String>? reviewQueries,
    List<String>? tagQueries,
    List<String>? untaggedQueries,
    String? readStatus,
    int? ratingMin,
    int? ratingMax,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
  }) {
    return SearchCriteria(
      titleQueries: titleQueries ?? this.titleQueries,
      authorQueries: authorQueries ?? this.authorQueries,
      descriptionQueries: descriptionQueries ?? this.descriptionQueries,
      reviewQueries: reviewQueries ?? this.reviewQueries,
      tagQueries: tagQueries ?? this.tagQueries,
      untaggedQueries: untaggedQueries ?? this.untaggedQueries,
      readStatus: readStatus ?? this.readStatus,
      ratingMin: ratingMin ?? this.ratingMin,
      ratingMax: ratingMax ?? this.ratingMax,
      addedAtFrom: addedAtFrom ?? this.addedAtFrom,
      addedAtTo: addedAtTo ?? this.addedAtTo,
    );
  }

  Map<String, dynamic> toRpcParams() {
    final params = <String, dynamic>{};

    if (titleQueries.isNotEmpty) {
      params['title_queries'] = titleQueries;
    }
    if (authorQueries.isNotEmpty) {
      params['author_queries'] = authorQueries;
    }
    if (descriptionQueries.isNotEmpty) {
      params['description_queries'] = descriptionQueries;
    }
    if (reviewQueries.isNotEmpty) {
      params['review_queries'] = reviewQueries;
    }
    if (tagQueries.isNotEmpty) {
      params['tag_queries'] = tagQueries;
    }
    if (untaggedQueries.isNotEmpty) {
      params['untagged_queries'] = untaggedQueries;
    }
    if (readStatus != null) {
      params['read_status'] = readStatus;
    }
    if (ratingMin != null) {
      params['rating_min'] = ratingMin;
    }
    if (ratingMax != null) {
      params['rating_max'] = ratingMax;
    }
    if (addedAtFrom != null) {
      params['added_at_from'] = addedAtFrom!.toIso8601String();
    }
    if (addedAtTo != null) {
      params['added_at_to'] = addedAtTo!.toIso8601String();
    }

    return params;
  }
}
