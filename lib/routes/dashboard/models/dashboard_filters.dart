import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DashboardFilters {
  final DateTime? startDate;
  final DateTime? endDate;
  final DateFilterPreset datePreset;
  final String discoveryCategory;

  const DashboardFilters({
    this.startDate,
    this.endDate,
    this.datePreset = DateFilterPreset.month,
    this.discoveryCategory = 'latest',
  });

  DashboardFilters copyWith({
    DateTime? startDate,
    DateTime? endDate,
    DateFilterPreset? datePreset,
    String? discoveryCategory,
    bool clearDates = false,
  }) {
    return DashboardFilters(
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      datePreset: datePreset ?? this.datePreset,
      discoveryCategory: discoveryCategory ?? this.discoveryCategory,
    );
  }

  Map<String, String> toMap() {
    return {
      if (datePreset != .month) ...{
        'date_preset': datePreset.value,
        if (startDate != null) 'date_min': startDate!.toIso8601String(),
        if (endDate != null) 'date_max': endDate!.toIso8601String(),
      },
      if (discoveryCategory != 'latest') 'category': discoveryCategory,
    };
  }

  factory DashboardFilters.fromMap(Map<String, String> map) {
    final DateTime now = .now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 1).subtract(1.ms);

    final DateFilterPreset preset = .fromValue(map['date_preset'] ?? 'month');

    return DashboardFilters(
      datePreset: preset,
      startDate: map['date_min'] != null
          ? DateTime.tryParse(map['date_min']!)
          : (map['date_preset'] == null ? firstDayOfMonth : null),
      endDate: map['date_max'] != null
          ? DateTime.tryParse(map['date_max']!)
          : (map['date_preset'] == null ? lastDayOfMonth : null),
      discoveryCategory: map['category'] ?? 'latest',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardFilters &&
          runtimeType == other.runtimeType &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          datePreset == other.datePreset &&
          discoveryCategory == other.discoveryCategory;

  @override
  int get hashCode =>
      startDate.hashCode ^ endDate.hashCode ^ datePreset.hashCode ^ discoveryCategory.hashCode;
}
