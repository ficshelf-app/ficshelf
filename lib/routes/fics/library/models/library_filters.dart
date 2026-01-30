import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/models/sort_field.dart';

class LibraryFilters {
  final String searchQuery;
  final ReadStatus readStatus;
  final SortField sortField;
  final bool sortAscending;
  final DateTime? dateMin;
  final DateTime? dateMax;
  final DateFilterPreset datePreset;
  final int ratingMin;

  const LibraryFilters({
    this.searchQuery = '',
    this.readStatus = .all,
    this.sortField = .addedAt,
    this.sortAscending = false,
    this.dateMin,
    this.dateMax,
    this.datePreset = .all,
    this.ratingMin = 0,
  });

  LibraryFilters copyWith({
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
    return LibraryFilters(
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

  Map<String, String> toMap() {
    return {
      if (searchQuery.isNotEmpty) 'q': searchQuery,
      if (readStatus != .all) 'status': readStatus.value,
      if (sortField != .addedAt) 'sort': sortField.value,
      if (sortAscending) 'order': 'asc',
      if (datePreset != .all) 'date_preset': datePreset.value,
      if (dateMin != null) 'date_min': dateMin!.toIso8601String(),
      if (dateMax != null) 'date_max': dateMax!.toIso8601String(),
      if (ratingMin > 0) 'rating': ratingMin.toString(),
    };
  }

  factory LibraryFilters.fromMap(Map<String, String> map) {
    return LibraryFilters(
      searchQuery: map['q'] ?? '',
      readStatus: .fromValue(map['status']),
      sortField: .fromValue(map['sort']),
      sortAscending: map['order'] == 'asc',
      datePreset: .fromValue(map['date_preset']),
      dateMin: map['date_min'] != null ? DateTime.tryParse(map['date_min']!) : null,
      dateMax: map['date_max'] != null ? DateTime.tryParse(map['date_max']!) : null,
      ratingMin: int.tryParse(map['rating'] ?? '0') ?? 0,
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
      other is LibraryFilters &&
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
