import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:material_ui/material_ui.dart';

class FilterStatusGrid extends StatelessWidget {
  final ReadStatus? selectedStatus;
  final ValueChanged<ReadStatus?> onChanged;

  const FilterStatusGrid({super.key, required this.selectedStatus, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final statuses = [
      ReadStatus.all,
      ReadStatus.unread,
      ReadStatus.reading,
      ReadStatus.finished,
      ReadStatus.abandoned,
    ];

    return SelectionChipGroup<ReadStatus>(
      selected: selectedStatus ?? ReadStatus.all,
      options: statuses.map((status) => SelectionChipOption(value: status, label: status.label)),
      onChanged: (status) => onChanged(status == .all ? null : status),
    );
  }
}

class FilterWordCountGrid extends StatelessWidget {
  final int? wordsMin;
  final int? wordsMax;
  final void Function(int? min, int? max) onChanged;

  const FilterWordCountGrid({
    super.key,
    required this.wordsMin,
    required this.wordsMax,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ranges = [
      (null, null, 'Any'),
      (null, 1000, '< 1k'),
      (1000, 10000, '1k - 10k'),
      (10000, 50000, '10k - 50k'),
      (50000, null, '50k+'),
    ];

    return SelectionChipGroup<(int?, int?, String)>(
      selected: ranges.firstWhere((range) => wordsMin == range.$1 && wordsMax == range.$2),
      options: ranges.map((range) => SelectionChipOption(value: range, label: range.$3)),
      onChanged: (range) => onChanged(range.$1, range.$2),
    );
  }
}

class FilterFicStatusGrid extends StatelessWidget {
  final FicStatus? selectedStatus;
  final ValueChanged<FicStatus?> onChanged;

  const FilterFicStatusGrid({super.key, required this.selectedStatus, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SelectionChipGroup<FicStatus?>(
      selected: selectedStatus,
      options: [
        const SelectionChipOption(value: null, label: 'Any'),
        SelectionChipOption(value: FicStatus.ongoing, label: FicStatus.ongoing.label),
        SelectionChipOption(value: FicStatus.complete, label: FicStatus.complete.label),
      ],
      onChanged: onChanged,
    );
  }
}
