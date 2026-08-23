String labelForPreset(String preset) {
  return switch (preset) {
    'all' => 'All Time',
    'month' => 'This Month',
    'year' => 'This Year',
    'last_month' => 'Last Month',
    'last_year' => 'Last Year',
    'custom' => 'Custom',
    _ => throw ArgumentError('Invalid preset: $preset'),
  };
}

String? labelForPresetPrevious(String preset) {
  return switch (preset) {
    'month' => 'last month',
    'year' => 'last year',
    'last_month' => 'two months ago',
    'last_year' => 'two years ago',
    _ => null,
  };
}

DateTime startDateForPreset(String preset) {
  final now = DateTime.now();

  return switch (preset) {
    'all' => DateTime(2000),
    'month' => DateTime(now.year, now.month, 1),
    'year' => DateTime(now.year, 1, 1),
    'last_month' => DateTime(now.year, now.month - 1, 1),
    'last_year' => DateTime(now.year - 1, 1, 1),
    _ => throw ArgumentError('Invalid preset: $preset'),
  };
}

DateTime endDateForPreset(String preset) {
  final now = DateTime.now();

  return switch (preset) {
    'all' => DateTime(3000),
    'month' => DateTime(now.year, now.month + 1, 1, 0, 0, -1),
    'year' => DateTime(now.year + 1, 1, 1, 0, 0, -1),
    'last_month' => DateTime(now.year, now.month, 1, 0, 0, -1),
    'last_year' => DateTime(now.year, 1, 1, 0, 0, -1),
    _ => throw ArgumentError('Invalid preset: $preset'),
  };
}

DateTime? previousStartDateForPreset(String preset) {
  if (preset == 'custom') return null;

  final currentPreset = startDateForPreset(preset);

  return switch (preset) {
    'all' => null,
    'month' => currentPreset.copyWith(month: currentPreset.month - 1),
    'year' => currentPreset.copyWith(year: currentPreset.year - 1),
    'last_month' => currentPreset.copyWith(month: currentPreset.month - 1),
    'last_year' => currentPreset.copyWith(year: currentPreset.year - 1),
    _ => throw ArgumentError('Invalid preset: $preset'),
  };
}

DateTime? previousEndDateForPreset(String preset) {
  if (preset == 'custom') return null;

  final currentPreset = endDateForPreset(preset);

  return switch (preset) {
    'all' => null,
    'month' => currentPreset.copyWith(
      month: currentPreset.month,
      day: 1,
      hour: 0,
      minute: 0,
      second: -1,
    ),
    'year' => currentPreset.copyWith(
      year: currentPreset.year,
      month: 1,
      day: 1,
      hour: 0,
      minute: 0,
      second: -1,
    ),
    'last_month' => currentPreset.copyWith(
      month: currentPreset.month,
      day: 1,
      hour: 0,
      minute: 0,
      second: -1,
    ),
    'last_year' => currentPreset.copyWith(
      year: currentPreset.year,
      month: 1,
      day: 1,
      hour: 0,
      minute: 0,
      second: -1,
    ),
    _ => throw ArgumentError('Invalid preset: $preset'),
  };
}
