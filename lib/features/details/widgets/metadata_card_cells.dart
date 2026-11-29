import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MetadataDatePills extends StatelessWidget {
  const new({required this.created, required this.added, super.key});
  final String created;
  final String added;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _DatePill(label: 'Created', value: created).expanded(),
        const SizedBox(width: AppSpacing.sm),
        _DatePill(label: 'Added', value: added).expanded(),
      ],
    );
  }
}

class _DatePill extends StatelessWidget {
  const new({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.round),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: theme.typography.emphasized.labelSmall.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: theme.typography.emphasized.labelLarge),
          ),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
    );
  }
}
