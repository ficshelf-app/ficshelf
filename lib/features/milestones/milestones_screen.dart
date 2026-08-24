import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/milestones/use_milestones_controller.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_grid.dart';
import 'package:ficshelf/features/milestones/widgets/milestones_summary_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class MilestonesScreen extends HookWidget {
  const MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useMilestonesController();
    final newCount = controller.newCount;

    return Scaffold(
      appBar: AppBar(leading: const ShellDrawerButton(), title: const Text('Milestones')),
      body: RefreshIndicator(
        onRefresh: controller.onRefresh,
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
                    MilestonesSummaryRow(
                      unlockedCount: controller.unlockedCount,
                      newCount: controller.newCount,
                      lockedCount: controller.lockedCount,
                    ),
                  ],
                ),
                AppSection(
                  header: AppSectionHeader(
                    title: 'Milestones',
                    subtitle: newCount > 0
                        ? '$newCount new milestone${newCount == 1 ? '' : 's'} waiting for you'
                        : 'Everything you have unlocked and what comes next',
                  ),
                  child: switch (controller.statsSnapshot.connectionState) {
                    .waiting =>
                      const CircularProgressIndicator().paddingOnly(top: 20, bottom: 20).toCenter(),
                    _ => MilestoneGrid(
                      stats: controller.statsSnapshot.data,
                      seenIds: controller.seenIds,
                    ).paddingOnly(bottom: AppSpacing.xs),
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
