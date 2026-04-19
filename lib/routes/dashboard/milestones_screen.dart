import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/milestone.dart';
import 'package:ficshelf/routes/dashboard/components/milestone_grid.dart';
import 'package:ficshelf/services/milestone_service.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class MilestonesScreen extends HookWidget {
  const MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final milestoneService = useMemoized(() => getIt<MilestoneService>());
    final statsSnapshot = useStream(
      useMemoized(() => db.queryMilestoneStats().watchSingleOrNull()),
    );
    final stats = statsSnapshot.data;

    final unlockedCount = useMemoized(
      () => stats == null
          ? 0
          : kAllMilestones.where((milestone) => milestone.isUnlocked(stats)).length,
      [stats],
    );
    final newCount = useMemoized(
      () => stats == null
          ? 0
          : kAllMilestones
                .where(
                  (milestone) =>
                      milestone.isUnlocked(stats) && !milestoneService.isSeen(milestone.id),
                )
                .length,
      [stats],
    );
    final lockedCount = kAllMilestones.length - unlockedCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Milestones')),
      body: RefreshIndicator(
        onRefresh: db.triggerRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: .only(bottom: MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: .stretch,
            children: AnimateList(
              interval: 100.ms,
              effects: [
                const FadeEffect(duration: Duration(milliseconds: 400)),
                const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
              ],
              children: [
                Column(
                  children: [
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        _MilestoneSummaryTile(
                          label: 'Unlocked',
                          value: '$unlockedCount',
                          icon: Icons.workspace_premium_rounded,
                          tone: context.primary,
                        ).expanded(),
                        _MilestoneSummaryTile(
                          label: 'New',
                          value: '$newCount',
                          icon: Icons.fiber_new_rounded,
                          tone: context.tertiary,
                        ).expanded(),
                        _MilestoneSummaryTile(
                          label: 'Locked',
                          value: '$lockedCount',
                          icon: Icons.lock_outline_rounded,
                          tone: context.onSurfaceVariant,
                        ).expanded(),
                      ],
                    ).paddingHorizontal(AppSpacing.md),
                  ],
                ),
                AppSection(
                  header: AppSectionHeader(
                    title: 'Milestones',
                    subtitle: newCount > 0
                        ? '$newCount new milestone${newCount == 1 ? '' : 's'} waiting for you'
                        : 'Everything you have unlocked and what comes next',
                  ),
                  child: switch (statsSnapshot.connectionState) {
                    .waiting =>
                      const CircularProgressIndicator().paddingOnly(top: 20, bottom: 20).toCenter(),
                    _ => MilestoneGrid(stats: stats).paddingOnly(bottom: AppSpacing.xs),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MilestoneSummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tone;

  const _MilestoneSummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: .circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 18),
          Text(value, style: context.headlineSmall?.copyWith(fontWeight: .w700)),
          Text(label, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
