import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_controller.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardMilestonesCard extends StatelessWidget {
  const new(this.progress, {super.key});

  final MilestoneProgress progress;

  @override
  Widget build(BuildContext context) {
    final (:unlocked, :total, :unseen) = progress;
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return AppSection(
      header: AppSectionHeader(
        title: 'Milestones',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: 'View all',
          onPressed: () => context.router.navigate(const MilestonesRoute()),
        ),
      ),
      child: M3ECard(
        variant: .filled,
        color: scheme.surfaceContainerLow,
        borderRadius: .circular(AppRadius.lg),
        padding: const .all(AppSpacing.md),
        onPressed: () => context.router.navigate(const MilestonesRoute()),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(M3EIcons.emoji_events, color: scheme.warning, size: AppIconSize.lg),
                Expanded(
                  child: Row(
                    crossAxisAlignment: .baseline,
                    textBaseline: .alphabetic,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        '$unlocked',
                        style: typeScale.headlineSmall.copyWith(
                          fontWeight: .w700,
                          height: 1,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        'of $total unlocked',
                        style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (unseen > 0)
                  Text(
                    '$unseen new',
                    style: typeScale.labelMedium.copyWith(color: scheme.warning, fontWeight: .w700),
                  ),
                Icon(
                  M3EIcons.chevron_right,
                  size: AppIconSize.md,
                  color: scheme.onSurfaceVariant.alphaPercent(60),
                ),
              ],
            ),
            M3EProgressIndicator.linear(
              value: total == 0 ? 0 : unlocked / total,
              color: scheme.warning,
              trackColor: scheme.onSurface.alphaPercent(12),
              semanticsLabel: 'Milestones unlocked',
            ),
          ],
        ),
      ).paddingSymmetric(horizontal: AppSpacing.sm),
    );
  }
}
