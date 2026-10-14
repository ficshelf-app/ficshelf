import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsQuickStats extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;

  const DetailsQuickStats({super.key, required this.isLoading, required this.fic});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const CustomShimmer(
        height: 64,
        width: .infinity,
        radius: AppRadius.lg,
      ).paddingHorizontal(AppSpacing.lg);
    }

    if (fic == null) return const SizedBox.shrink();

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final wordCount = NumberFormat.compact().format(fic!.words);
    final chapterCount = fic!.chapters?.toString() ?? '?';
    final isComplete = fic!.status == FicStatus.complete;
    final statusLabel = fic!.status.label;
    final updatedDate = fic!.updatedAt != null
        ? DateFormat('MMM y').format(fic!.updatedAt!)
        : 'Unknown';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const .symmetric(horizontal: AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          _StatChip(
            icon: M3EIcons.notes_rounded,
            label: '$wordCount words',
            scheme: scheme,
            typeScale: typeScale,
          ),
          _StatChip(
            icon: M3EIcons.format_list_numbered_rounded,
            label: '$chapterCount chs',
            scheme: scheme,
            typeScale: typeScale,
          ),
          _StatChip(
            icon: isComplete ? M3EIcons.done_rounded : M3EIcons.autorenew_rounded,
            label: statusLabel,
            color: isComplete ? scheme.success : scheme.tertiary,
            scheme: scheme,
            typeScale: typeScale,
          ),
          _StatChip(
            icon: M3EIcons.schedule_rounded,
            label: 'Updated $updatedDate',
            scheme: scheme,
            typeScale: typeScale,
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final M3EColorScheme scheme;
  final M3ETypeScale typeScale;

  const _StatChip({
    required this.icon,
    required this.label,
    this.color,
    required this.scheme,
    required this.typeScale,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const .symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xxs,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(icon, size: 14, color: effectiveColor),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: typeScale.labelSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: effectiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
