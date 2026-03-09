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
import 'package:intl/intl.dart';

@RoutePage()
class MilestonesScreen extends HookWidget {
  const MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final milestoneService = useMemoized(() => getIt<MilestoneService>());
    final bottomContentPadding = MediaQuery.of(context).padding.bottom;
    final statsSnapshot = useStream(
      useMemoized(() => db.watchMilestoneStats().watchSingleOrNull()),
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
    final wordsReadLabel = NumberFormat.compact().format(stats?.totalWordsRead ?? 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Milestones')),
      body: RefreshIndicator(
        onRefresh: db.triggerRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: .only(bottom: bottomContentPadding),
          child: Column(
            crossAxisAlignment: .stretch,
            children: AnimateList(
              interval: 100.ms,
              effects: [
                const FadeEffect(duration: Duration(milliseconds: 400)),
                const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
              ],
              children: [
                AppSection(
                  header: const AppSectionHeader(
                    title: 'Milestones',
                    subtitle: 'Track the reading achievements you have unlocked',
                  ),
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: context.surfaceContainerLow,
                          borderRadius: .circular(AppRadius.lg),
                          border: Border.all(color: context.outline.alphaPercent(10)),
                        ),
                        child: Column(
                          crossAxisAlignment: .stretch,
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
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              decoration: BoxDecoration(
                                color: context.surface,
                                borderRadius: .circular(AppRadius.md),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: context.primary.alphaPercent(10),
                                      shape: .circle,
                                    ),
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      color: context.primary,
                                      size: 20,
                                    ).toCenter(),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Column(
                                    crossAxisAlignment: .start,
                                    children: [
                                      Text(
                                        'Words read toward milestones',
                                        style: context.titleSmall?.copyWith(fontWeight: .w700),
                                      ),
                                      Text(
                                        '$wordsReadLabel words tracked',
                                        style: context.bodySmall?.copyWith(
                                          color: context.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ).expanded(),
                                ],
                              ).paddingAll(AppSpacing.md),
                            ),
                          ],
                        ).paddingAll(AppSpacing.md),
                      ).paddingHorizontal(AppSpacing.md),
                    ],
                  ),
                ),
                AppSection(
                  header: AppSectionHeader(
                    title: 'Achievement Grid',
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
      decoration: BoxDecoration(color: context.surface, borderRadius: .circular(AppRadius.md)),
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
