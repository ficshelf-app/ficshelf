import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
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
      appBar: M3EAppBar.top(leading: shellDrawerLeading(context), title: const Text('Milestones')),
      body: controller.hasError
          ? AppStateView.error(
              title: "Couldn't load milestones",
              message: userMessage(controller.error),
              onRetry: controller.onRetry,
            )
          : M3ERefreshIndicator.contained(
              onRefresh: controller.onRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: .only(bottom: AppChrome.shellScrollClearance(context)),
                child: ReadingColumn(
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      if (controller.isLoading)
                        const M3ELoadingIndicator().paddingVertical(AppSpacing.lg).toCenter()
                      else ...[
                        MilestonesProgress(
                          unlockedCount: controller.unlocks.length,
                          totalCount: kAllMilestones.length,
                          newCount: controller.newCount,
                        ),
                        MilestoneSections(unlocks: controller.unlocks, stats: controller.stats),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
