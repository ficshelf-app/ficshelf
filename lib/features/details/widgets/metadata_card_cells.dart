import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MetadataDatePills extends StatelessWidget {
  final String created;
  final String added;

  const MetadataDatePills({super.key, required this.created, required this.added});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _DatePill(label: 'Created', value: created).expanded(),
        const SizedBox(width: AppSpacing.xs),
        _DatePill(label: 'Added', value: added).expanded(),
      ],
    );
  }
}

class _DatePill extends StatelessWidget {
  final String label;
  final String value;

  const _DatePill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(M3EShapes.full),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: theme.typeScale.labelSmall.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: theme.typeScale.labelLarge.copyWith(fontWeight: .w700)),
          ),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.sm + AppSpacing.xxs, vertical: AppSpacing.xs + 1),
    );
  }
}
