import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Date filter sheet: preset chips above an always-visible range calendar.
/// Tapping a preset chip loads that range into the calendar; tapping days in
/// the calendar switches the selection to custom. Commits via the Apply
/// button — nothing pops until then.
class DateFilterSheet extends HookWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final String initialPreset;

  const DateFilterSheet({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
    required this.initialPreset,
  });

  /// Presents the date filter sheet using the app's default Material bottom sheet
  /// ([showM3EModalBottomSheet]).
  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    DateTime? initialStartDate,
    DateTime? initialEndDate,
    required String initialPreset,
  }) {
    return showM3EModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (sheetContext) => DateFilterSheet(
        initialStartDate: initialStartDate,
        initialEndDate: initialEndDate,
        initialPreset: initialPreset,
      ),
    );
  }

  static const _presets = ['all', 'month', 'year', 'last_month', 'last_year', 'custom'];

  static DateTime _clamp(DateTime date, DateTime first, DateTime last) {
    if (date.isBefore(first)) return first;
    if (date.isAfter(last)) return last;
    return date;
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    // Keep the calendar's month span small: the range picker lays out every
    // month between firstDate and the anchored month on the first frame (no
    // fixed item extents), so a wide span (e.g. 2000→now) locks up web.
    // Presets outside this window are clamped for display only — the applied
    // filter still uses the preset's real bounds.
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 3, now.month, 1);
    final lastDate = DateTime(now.year + 1, now.month, 1);
    final startDate = useState<DateTime?>(initialStartDate);
    final endDate = useState<DateTime?>(initialEndDate);
    final preset = useState<String>(initialPreset);
    final isCustom = preset.value == 'custom';

    void selectPreset(String p) {
      preset.value = p;
      if (p == 'custom') {
        return;
      }
      // Load the preset's range into the calendar, clamped to its bounds
      // ('all' ends at DateTime(3000), past the calendar's lastDate).
      startDate.value = _clamp(startDateForPreset(p), firstDate, lastDate);
      endDate.value = _clamp(endDateForPreset(p), firstDate, lastDate);
    }

    void pickDay(DateTime date) {
      // Any manual day tap makes the selection custom.
      preset.value = 'custom';
    }

    void apply() {
      Navigator.of(context).pop({
        'preset': preset.value,
        if (isCustom) 'startDate': startDate.value,
        if (isCustom) 'endDate': endDate.value,
      });
    }

    final canApply = !isCustom || (startDate.value != null && endDate.value != null);

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Filter by Date',
                style: theme.typeScale.headlineSmall.copyWith(
                  fontWeight: .bold,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _presets)
                    M3EChip(
                      type: .filter,
                      label: labelForPreset(p),
                      selected: preset.value == p,
                      onPressed: () => selectPreset(p),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: M3ECalendarDateRangePicker(
                firstDate: firstDate,
                lastDate: lastDate,
                initialStartDate: startDate.value,
                initialEndDate: endDate.value,
                onStartDateChanged: (date) {
                  pickDay(date);
                  startDate.value = date;
                  // The calendar cleared its end on a fresh start tap (it can't
                  // signal that — onEndDateChanged is non-nullable), so drop
                  // the stale end here to keep Apply gated correctly.
                  endDate.value = null;
                },
                onEndDateChanged: (date) {
                  pickDay(date);
                  endDate.value = date;
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: M3EButton(
                style: .filled,
                size: .md,
                onPressed: canApply ? apply : null,
                child: const Text('Apply Range'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
