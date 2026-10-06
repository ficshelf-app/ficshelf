import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_controller.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_milestone_section.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_quick_update_carousel.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_stats_section.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class DashboardScreen extends HookWidget {
  final DateTime? start;
  final DateTime? end;
  final String? preset;
  final String? category;

  const DashboardScreen({
    super.key,
    @QueryParam('start') this.start,
    @QueryParam('end') this.end,
    @QueryParam('preset') this.preset,
    @QueryParam('category') this.category,
  });

  @override
  Widget build(BuildContext context) {
    final controller = useDashboardController(
      start: start,
      end: end,
      preset: preset,
      category: category,
    );

    return Scaffold(
      appBar: const M3EAppBar.top(
        automaticallyImplyLeading: false,
        leading: ShellDrawerButton(),
        title: Text('Dashboard'),
      ),
      body: M3ERefreshIndicator.contained(
        onRefresh: controller.onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              DashboardMilestoneSection(
                activeMilestone: controller.activeMilestone,
                hasMultipleMilestones: controller.hasMultipleMilestones,
                onDismissMilestone: controller.onDismissMilestone,
                onDismissAllMilestones: controller.onDismissAllMilestones,
              ),
              DashboardQuickUpdateCarousel(
                currentlyReading: controller.currentlyReading,
                onViewAll: controller.onViewAllReading,
              ),
              DashboardStatsSection(
                ficsReadSnapshot: controller.ficsReadSnapshot,
                ficsReadPreviousSnapshot: controller.ficsReadPreviousSnapshot,
                authorsReadSnapshot: controller.authorsReadSnapshot,
                authorsReadPreviousSnapshot: controller.authorsReadPreviousSnapshot,
                wordsReadSnapshot: controller.wordsReadSnapshot,
                wordsReadPreviousSnapshot: controller.wordsReadPreviousSnapshot,
                dateFilterLabel: controller.dateFilterLabel,
                periodDescription: controller.periodDescription,
                isUnlocked: controller.isUnlocked,
                onOpenDateFilter: controller.onOpenDateFilter,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSection(
                header: const AppSectionHeader(
                  title: "Discovery",
                  subtitle: "See how your library's changed",
                ),
                child: DiscoverySection(
                  category: controller.discoveryCategory,
                  fics: controller.discoveryItems,
                  isLoading: controller.discoveryLoading,
                  onCategoryChanged: controller.onDiscoveryCategoryChanged,
                  onSeeAll: controller.onDiscoverySeeAll,
                ).paddingOnly(top: AppSpacing.sm),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}
