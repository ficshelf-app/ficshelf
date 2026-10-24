import 'package:ficshelf/features/library/data/search_criteria.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/foundation.dart';

@immutable
class LibraryQuery {
  const new({
    this.q,
    this.status,
    this.ficStatus,
    this.sort,
    this.order,
    this.preset,
    this.start,
    this.end,
    this.rating,
    this.shelf,
    this.wordsMin,
    this.wordsMax,
  });
  final String? q;
  final String? status;
  final String? ficStatus;
  final String? sort;
  final String? order;
  final String? preset;
  final DateTime? start;
  final DateTime? end;
  final int? rating;
  final String? shelf;
  final int? wordsMin;
  final int? wordsMax;

  Object get _key =>
      (q, status, ficStatus, sort, order, preset, start, end, rating, shelf, wordsMin, wordsMax);

  @override
  bool operator ==(Object other) => other is LibraryQuery && other._key == _key;

  @override
  int get hashCode => _key.hashCode;

  LibraryRoute toRoute() => LibraryRoute(
    q: q,
    status: status,
    ficStatus: ficStatus,
    sort: sort,
    order: order,
    preset: preset,
    start: start,
    end: end,
    rating: rating,
    shelf: shelf,
    wordsMin: wordsMin,
    wordsMax: wordsMax,
  );

  bool get isDefault =>
      q == null &&
      status == null &&
      ficStatus == null &&
      sort == null &&
      order == null &&
      preset == null &&
      start == null &&
      end == null &&
      rating == null &&
      shelf == null &&
      wordsMin == null &&
      wordsMax == null;

  String get sortField => sort ?? 'added_at';
  String get sortDirection => order ?? 'desc';

  SearchCriteria get searchCriteria => SearchCriteria.fromRouteParams(
    query: q,
    shelfId: shelf,
    status: status,
    ficStatus: ficStatus,
    rating: rating,
    preset: preset,
    start: start,
    end: end,
    wMin: wordsMin,
    wMax: wordsMax,
  );

  LibraryQuery withCriteria(SearchCriteria criteria) => copyWith(
    q: () => criteria.query,
    shelf: () => criteria.shelfId,
    status: () => criteria.readStatus?.value,
    ficStatus: () => criteria.ficStatus?.value,
    rating: () => criteria.ratingMin,
    preset: () => criteria.datePreset,
    start: () => criteria.startDate,
    end: () => criteria.endDate,
    wordsMin: () => criteria.wordsMin,
    wordsMax: () => criteria.wordsMax,
  );

  LibraryQuery copyWith({
    String? Function()? q,
    String? Function()? status,
    String? Function()? ficStatus,
    String? Function()? sort,
    String? Function()? order,
    String? Function()? preset,
    DateTime? Function()? start,
    DateTime? Function()? end,
    int? Function()? rating,
    String? Function()? shelf,
    int? Function()? wordsMin,
    int? Function()? wordsMax,
  }) {
    return LibraryQuery(
      q: q != null ? q() : this.q,
      status: status != null ? status() : this.status,
      ficStatus: ficStatus != null ? ficStatus() : this.ficStatus,
      sort: sort != null ? sort() : this.sort,
      order: order != null ? order() : this.order,
      preset: preset != null ? preset() : this.preset,
      start: start != null ? start() : this.start,
      end: end != null ? end() : this.end,
      rating: rating != null ? rating() : this.rating,
      shelf: shelf != null ? shelf() : this.shelf,
      wordsMin: wordsMin != null ? wordsMin() : this.wordsMin,
      wordsMax: wordsMax != null ? wordsMax() : this.wordsMax,
    );
  }
}
