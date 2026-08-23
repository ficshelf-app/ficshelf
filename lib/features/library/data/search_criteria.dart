import 'package:freezed_annotation/freezed_annotation.dart';

part 'search_criteria.freezed.dart';

@freezed
abstract class SearchCriteria with _$SearchCriteria {
  const SearchCriteria._();

  const factory SearchCriteria({
    String? query,
    String? readStatus,
    String? ficStatus,
    int? ratingMin,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
    String? shelfId,
    int? wordsMin,
    int? wordsMax,
  }) = _SearchCriteria;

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
}
