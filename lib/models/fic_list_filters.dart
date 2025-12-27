class FicListFilters {
  final String searchQuery;
  final String readStatus;
  final String sortField;
  final bool sortAscending;
  final DateTime? dateMin;
  final DateTime? dateMax;
  final String? datePreset;
  final int ratingMin;

  const FicListFilters({
    this.searchQuery = '',
    this.readStatus = 'all',
    this.sortField = 'added_at',
    this.sortAscending = false,
    this.dateMin,
    this.dateMax,
    this.datePreset = 'all',
    this.ratingMin = 0,
  });

  FicListFilters copyWith({
    String? searchQuery,
    String? readStatus,
    String? sortField,
    bool? sortAscending,
    DateTime? dateMin,
    DateTime? dateMax,
    String? datePreset,
    int? ratingMin,
    bool clearDates = false,
  }) {
    return FicListFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      readStatus: readStatus ?? this.readStatus,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
      dateMin: clearDates ? null : (dateMin ?? this.dateMin),
      dateMax: clearDates ? null : (dateMax ?? this.dateMax),
      datePreset: datePreset ?? this.datePreset,
      ratingMin: ratingMin ?? this.ratingMin,
    );
  }

  // Helper to check if filters are default
  bool get isDefault =>
      searchQuery.isEmpty &&
      readStatus == 'all' &&
      dateMin == null &&
      dateMax == null &&
      ratingMin == 0 &&
      sortField == 'added_at' &&
      !sortAscending;
}
