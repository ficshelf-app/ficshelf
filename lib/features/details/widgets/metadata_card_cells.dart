import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class MetadataStatsBand extends StatelessWidget {
  final int words;
  final String chapters;

  const MetadataStatsBand({super.key, required this.words, required this.chapters});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: M3EShapes.radiusLarge,
      child: Row(
        children: [
          _BandStat(
            label: 'Words',
            value: NumberFormat.decimalPattern().format(words),
            icon: M3EIcons.notes_rounded,
          ).expanded(),
          Container(
            width: 1,
            height: 44,
            color: scheme.outlineVariant.alphaPercent(50),
          ).paddingHorizontal(AppSpacing.sm),
          _BandStat(
            label: 'Chapters',
            value: chapters,
            icon: M3EIcons.format_list_numbered_rounded,
          ).expanded(),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
    );
  }
}

class _BandStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _BandStat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          padding: const .all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer.alphaPercent(45),
            borderRadius: BorderRadius.circular(M3EShapes.full),
          ),
          child: Icon(icon, size: 18, color: scheme.tertiary),
        ),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              label,
              style: theme.typeScale.labelMedium.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: .w600,
              ),
            ),
            FittedBox(
              fit: .scaleDown,
              alignment: .centerLeft,
              child: Text(value, style: theme.typeScale.titleLarge.copyWith(fontWeight: .w800)),
            ),
          ],
        ).expanded(),
      ],
    );
  }
}

class MetadataStatusHero extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const MetadataStatusHero({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final isComplete = icon == M3EIcons.done_rounded;
    final statusColor = isComplete ? scheme.success : scheme.tertiary;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: M3EShapes.radiusLarge,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(M3EShapes.full),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            padding: const .all(AppSpacing.md),
            decoration: BoxDecoration(
              color: statusColor.alphaPercent(25),
              borderRadius: BorderRadius.circular(M3EShapes.full),
            ),
            child: Icon(icon, size: 20, color: statusColor),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                label,
                style: theme.typeScale.labelMedium.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: .w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                value,
                style: theme.typeScale.titleMedium.copyWith(fontWeight: .w800, color: statusColor),
              ),
            ],
          ).expanded(),
        ],
      ).paddingSymmetric(vertical: AppSpacing.sm).paddingOnly(right: AppSpacing.sm),
    );
  }
}

class MetadataDatePills extends StatelessWidget {
  final String created;
  final String updated;
  final String added;

  const MetadataDatePills({
    super.key,
    required this.created,
    required this.updated,
    required this.added,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _DatePill(label: 'Created', value: created).expanded(),
        const SizedBox(width: AppSpacing.xs),
        _DatePill(label: 'Updated', value: updated).expanded(),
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
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: theme.typeScale.labelLarge.copyWith(fontWeight: .w700)),
          ),
        ],
      ).paddingAll(AppSpacing.sm),
    );
  }
}
