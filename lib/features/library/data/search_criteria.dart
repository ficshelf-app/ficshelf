import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:flutter/foundation.dart';

const Object _sentinel = Object();

@immutable
class SearchCriteria {
  const new({
    this.query,
    this.shelfId,
    this.readStatus,
    this.ficStatus,
    this.ratingMin,
    this.datePreset,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? addedAtFrom,
    DateTime? addedAtTo,
    this.wordsMin,
    this.wordsMax,
  }) : startDate = startDate ?? addedAtFrom,
       endDate = endDate ?? addedAtTo;

  factory fromRouteParams({
    String? query,
    String? shelfId,
    String? status,
    String? ficStatus,
    int? rating,
    String? preset,
    DateTime? start,
    DateTime? end,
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
      startDate: start,
      endDate: end,
      wordsMin: wMin,
      wordsMax: wMax,
    );
  }
  final String? query;
  final String? shelfId;
  final ReadStatus? readStatus;
  final FicStatus? ficStatus;
  final int? ratingMin;
  final String? datePreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? wordsMin;
  final int? wordsMax;

  DateTime? get addedAtFrom =>
      startDate ??
      (datePreset != null && datePreset != 'all' ? startDateForPreset(datePreset!) : null);

  DateTime? get addedAtTo =>
      endDate ?? (datePreset != null && datePreset != 'all' ? endDateForPreset(datePreset!) : null);

  bool get isEmpty => (query == null || query!.isEmpty) && shelfId == null && !isActive;

  bool get isActive =>
      readStatus != null ||
      ficStatus != null ||
      (ratingMin != null && ratingMin! > 0) ||
      (datePreset != null && datePreset != 'all') ||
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
    if ((datePreset != null && datePreset != 'all') || startDate != null || endDate != null) {
      count++;
    }
    if (wordsMin != null || wordsMax != null) {
      count++;
    }
    return count;
  }

  SearchCriteria copyWith({
    Object? query = _sentinel,
    Object? shelfId = _sentinel,
    Object? readStatus = _sentinel,
    Object? ficStatus = _sentinel,
    Object? ratingMin = _sentinel,
    Object? datePreset = _sentinel,
    Object? startDate = _sentinel,
    Object? endDate = _sentinel,
    Object? wordsMin = _sentinel,
    Object? wordsMax = _sentinel,
  }) {
    return SearchCriteria(
      query: identical(query, _sentinel) ? this.query : query as String?,
      shelfId: identical(shelfId, _sentinel) ? this.shelfId : shelfId as String?,
      readStatus: identical(readStatus, _sentinel) ? this.readStatus : readStatus as ReadStatus?,
      ficStatus: identical(ficStatus, _sentinel) ? this.ficStatus : ficStatus as FicStatus?,
      ratingMin: identical(ratingMin, _sentinel) ? this.ratingMin : ratingMin as int?,
      datePreset: identical(datePreset, _sentinel) ? this.datePreset : datePreset as String?,
      startDate: identical(startDate, _sentinel) ? this.startDate : startDate as DateTime?,
      endDate: identical(endDate, _sentinel) ? this.endDate : endDate as DateTime?,
      wordsMin: identical(wordsMin, _sentinel) ? this.wordsMin : wordsMin as int?,
      wordsMax: identical(wordsMax, _sentinel) ? this.wordsMax : wordsMax as int?,
    );
  }

  SearchCriteria clearFilters() {
    return SearchCriteria(query: query, shelfId: shelfId);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchCriteria &&
          runtimeType == other.runtimeType &&
          query == other.query &&
          shelfId == other.shelfId &&
          readStatus == other.readStatus &&
          ficStatus == other.ficStatus &&
          ratingMin == other.ratingMin &&
          datePreset == other.datePreset &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          wordsMin == other.wordsMin &&
          wordsMax == other.wordsMax;

  @override
  int get hashCode => Object.hash(
    query,
    shelfId,
    readStatus,
    ficStatus,
    ratingMin,
    datePreset,
    startDate,
    endDate,
    wordsMin,
    wordsMax,
  );
}
