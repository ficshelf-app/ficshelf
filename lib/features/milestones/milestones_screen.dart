import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/use_milestones_controller.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_sections.dart';
import 'package:ficshelf/features/milestones/widgets/milestones_progress.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class MilestonesScreen extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useMilestonesController();

    return Scaffold(
      appBar: const M3EAppBar.top(leading: ShellDrawerButton(), title: Text('Milestones')),
      body: M3ERefreshIndicator.contained(
        onRefresh: controller.onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: .only(bottom: AppChrome.shellScrollClearance(context)),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              MilestonesProgress(
                unlockedCount: controller.unlockedCount,
                totalCount: kAllMilestones.length,
                newCount: controller.newCount,
              ),
              switch (controller.statsSnapshot.connectionState) {
                .waiting =>
                  const M3EProgressIndicator.circular().paddingOnly(top: 20, bottom: 20).toCenter(),
                _ => MilestoneSections(
                  stats: controller.statsSnapshot.data,
                  seenIds: controller.seenIds,
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
