import 'package:ficshelf/models/read_status.dart';

class FilterState {
  final ReadStatus? readStatus;
  final int? ratingMin;
  final String? datePreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? wordsMin;
  final int? wordsMax;

  const FilterState({
    this.readStatus,
    this.ratingMin,
    this.datePreset,
    this.startDate,
    this.endDate,
    this.wordsMin,
    this.wordsMax,
  });

  factory FilterState.initial({
    String? status,
    int? rating,
    String? preset,
    DateTime? start,
    DateTime? end,
    int? wMin,
    int? wMax,
  }) {
    return FilterState(
      readStatus: status != null ? ReadStatus.fromValue(status) : null,
      ratingMin: rating,
      datePreset: preset,
      startDate: start,
      endDate: end,
      wordsMin: wMin,
      wordsMax: wMax,
    );
  }

  FilterState copyWith({
    ReadStatus? readStatus,
    int? ratingMin,
    String? datePreset,
    DateTime? startDate,
    DateTime? endDate,
    int? wordsMin,
    int? wordsMax,
  }) {
    return FilterState(
      readStatus: readStatus ?? this.readStatus,
      ratingMin: ratingMin ?? this.ratingMin,
      datePreset: datePreset ?? this.datePreset,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      wordsMin: wordsMin ?? this.wordsMin,
      wordsMax: wordsMax ?? this.wordsMax,
    );
  }

  bool get isActive =>
      readStatus != null ||
      (ratingMin != null && ratingMin! > 0) ||
      (datePreset != null && datePreset != 'all') ||
      wordsMin != null ||
      wordsMax != null;

  int get activeCount {
    int count = 0;
    if (readStatus != null) count++;
    if (ratingMin != null && ratingMin! > 0) count++;
    if (datePreset != null && datePreset != 'all') count++;
    if (wordsMin != null || wordsMax != null) count++;
    return count;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilterState &&
          runtimeType == other.runtimeType &&
          readStatus == other.readStatus &&
          ratingMin == other.ratingMin &&
          datePreset == other.datePreset &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          wordsMin == other.wordsMin &&
          wordsMax == other.wordsMax;

  @override
  int get hashCode =>
      readStatus.hashCode ^
      ratingMin.hashCode ^
      datePreset.hashCode ^
      startDate.hashCode ^
      endDate.hashCode ^
      wordsMin.hashCode ^
      wordsMax.hashCode;

  @override
  String toString() {
    return 'FilterState(readStatus: $readStatus, ratingMin: $ratingMin, datePreset: $datePreset, startDate: $startDate, endDate: $endDate, wordsMin: $wordsMin, wordsMax: $wordsMax)';
  }
}
