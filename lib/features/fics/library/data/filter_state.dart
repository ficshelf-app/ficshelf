import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'filter_state.freezed.dart';

@freezed
abstract class FilterState with _$FilterState {
  const FilterState._();

  const factory FilterState({
    ReadStatus? readStatus,
    FicStatus? ficStatus,
    int? ratingMin,
    String? datePreset,
    DateTime? startDate,
    DateTime? endDate,
    int? wordsMin,
    int? wordsMax,
  }) = _FilterState;

  factory FilterState.initial({
    String? status,
    String? ficStatus,
    int? rating,
    String? preset,
    DateTime? start,
    DateTime? end,
    int? wMin,
    int? wMax,
  }) {
    return FilterState(
      readStatus: status != null ? ReadStatus.fromValue(status) : null,
      ficStatus: ficStatus != null ? FicStatus.fromValue(ficStatus) : null,
      ratingMin: rating,
      datePreset: preset,
      startDate: start,
      endDate: end,
      wordsMin: wMin,
      wordsMax: wMax,
    );
  }

  bool get isActive =>
      readStatus != null ||
      ficStatus != null ||
      (ratingMin != null && ratingMin! > 0) ||
      (datePreset != null && datePreset != 'all') ||
      wordsMin != null ||
      wordsMax != null;

  int get activeCount {
    int count = 0;
    if (readStatus != null) count++;
    if (ficStatus != null) count++;
    if (ratingMin != null && ratingMin! > 0) count++;
    if (datePreset != null && datePreset != 'all') count++;
    if (wordsMin != null || wordsMax != null) count++;
    return count;
  }
}
