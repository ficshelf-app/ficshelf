import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'search_criteria.freezed.dart';

@freezed
abstract class SearchCriteria with _$SearchCriteria {
  const factory({
    String? query,
    String? shelfId,
    ReadStatus? readStatus,
    FicStatus? ficStatus,
    int? ratingMin,
    String? datePreset,
    DateTime? startDate,
    DateTime? endDate,
    int? wordsMin,
    int? wordsMax,
  }) = _SearchCriteria;
  const new _();

  factory fromRouteParams({
    String? query,
    String? shelfId,
    String? status,
    String? ficStatus,
    int? rating,
    String? preset,
    int? wMin,
    int? wMax,
  }) {
    return SearchCriteria(
      query: query,
      shelfId: shelfId,
      readStatus: status != null ? ReadStatus.fromValue(status) : null,
      ficStatus: ficStatus != null ? FicStatus.fromValue(ficStatus) : null,
      ratingMin: rating,
      datePreset: preset,
      wordsMin: wMin,
      wordsMax: wMax,
    );
  }

  bool get _hasPreset => datePreset != null && datePreset != 'all';

  DateTime? get addedAtFrom => startDate ?? (_hasPreset ? startDateForPreset(datePreset!) : null);

  DateTime? get addedAtTo => endDate ?? (_hasPreset ? endDateForPreset(datePreset!) : null);

  bool get isActive =>
      readStatus != null ||
      ficStatus != null ||
      (ratingMin != null && ratingMin! > 0) ||
      _hasPreset ||
      startDate != null ||
      endDate != null ||
      wordsMin != null ||
      wordsMax != null;

  int get activeCount {
    var count = 0;
    if (readStatus != null) {
      count++;
    }
    if (ficStatus != null) {
      count++;
    }
    if (ratingMin != null && ratingMin! > 0) {
      count++;
    }
    if (_hasPreset || startDate != null || endDate != null) {
      count++;
    }
    if (wordsMin != null || wordsMax != null) {
      count++;
    }
    return count;
  }

  SearchCriteria clearFilters() {
    return SearchCriteria(query: query, shelfId: shelfId);
  }
}
