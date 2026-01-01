import 'package:ficshelf/models/enums.dart';

class FicListFilters {
  final String searchQuery;
  final ReadStatus readStatus;
  final SortField sortField;
  final bool sortAscending;
  final DateTime? dateMin;
  final DateTime? dateMax;
  final DateFilterPreset datePreset;
  final int ratingMin;

  const FicListFilters({
    this.searchQuery = '',
    this.readStatus = .all,
    this.sortField = .addedAt,
    this.sortAscending = false,
    this.dateMin,
    this.dateMax,
    this.datePreset = .all,
    this.ratingMin = 0,
  });

  FicListFilters copyWith({
    String? searchQuery,
    ReadStatus? readStatus,
    SortField? sortField,
    bool? sortAscending,
    DateTime? dateMin,
    DateTime? dateMax,
    DateFilterPreset? datePreset,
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
      readStatus == .all &&
      dateMin == null &&
      dateMax == null &&
      ratingMin == 0 &&
      sortField == .addedAt &&
      !sortAscending;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FicListFilters &&
          runtimeType == other.runtimeType &&
          searchQuery == other.searchQuery &&
          readStatus == other.readStatus &&
          sortField == other.sortField &&
          sortAscending == other.sortAscending &&
          dateMin == other.dateMin &&
          dateMax == other.dateMax &&
          datePreset == other.datePreset &&
          ratingMin == other.ratingMin;

  @override
  int get hashCode =>
      searchQuery.hashCode ^
      readStatus.hashCode ^
      sortField.hashCode ^
      sortAscending.hashCode ^
      dateMin.hashCode ^
      dateMax.hashCode ^
      datePreset.hashCode ^
      ratingMin.hashCode;
}
