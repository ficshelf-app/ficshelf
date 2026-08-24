import 'package:ficshelf/core/widgets/domain/date_preset_selector.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final startDate = useState<DateTime?>(initialStartDate);
    final endDate = useState<DateTime?>(initialEndDate);
    final preset = useState<String>(initialPreset);

    return M3ESurface(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 4, 12),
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
            child: DatePresetSelector(
              selectedPreset: preset.value,
              startDate: startDate.value,
              endDate: endDate.value,
              style: .radios,
              onChanged: (selection) {
                preset.value = selection.preset;
                startDate.value = selection.startDate;
                endDate.value = selection.endDate;

                if (selection.preset != 'custom' ||
                    (selection.startDate != null && selection.endDate != null)) {
                  Navigator.of(context).pop({
                    'preset': selection.preset,
                    if (selection.startDate != null) 'startDate': selection.startDate,
                    if (selection.endDate != null) 'endDate': selection.endDate,
                  });
                }
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
