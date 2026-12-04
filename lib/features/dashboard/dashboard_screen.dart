import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_controller.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_banner_deck.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_quick_update_carousel.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_stats_section.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_section.dart';
import 'package:ficshelf/features/dashboard/widgets/fic_updates_summary.dart';
import 'package:ficshelf/prototype/responsive/prototype_pages.dart';
import 'package:ficshelf/prototype/responsive/responsive.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class DashboardScreen extends HookWidget {
  const new({
    super.key,
    @QueryParam('start') this.start,
    @QueryParam('end') this.end,
    @QueryParam('preset') this.preset,
    @visibleForTesting this.isAndroidWebOverride,
  });
  final DateTime? start;
  final DateTime? end;
  final String? preset;
  final bool? isAndroidWebOverride;

  @override
  Widget build(BuildContext context) {
    final controller = useDashboardController(isAndroidWebOverride: isAndroidWebOverride);
    final banners = [
      DashboardBannerDeck(
        banners: controller.banners,
        onDismissAll: controller.onDismissAllBanners,
      ),
      FicUpdatesSummary(
        updates: controller.ficUpdates,
        onMarkSeen: controller.onMarkUpdatesSeen,
        onOpenFic: controller.onOpenFic,
      ),
    ];
    final stats = DashboardStatsSection(start: start, end: end, preset: preset);
    const appBar = M3EAppBar.top(leading: ShellDrawerButton(), title: Text('Dashboard'));

    if (isWide(context)) {
      return Scaffold(
        appBar: appBar,
        body: DashboardColumns(
          banners: banners,
          reading: controller.currentlyReading,
          stats: stats,
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: M3ERefreshIndicator.contained(
        onRefresh: controller.onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              DashboardBannerDeck(
                banners: controller.banners,
                onDismissAll: controller.onDismissAllBanners,
              ),
              FicUpdatesSummary(
                updates: controller.ficUpdates,
                onMarkSeen: controller.onMarkUpdatesSeen,
                onOpenFic: controller.onOpenFic,
              ),
              DashboardQuickUpdateCarousel(
                currentlyReading: controller.currentlyReading,
                onViewAll: controller.onViewAllReading,
              ),
              const SizedBox(height: AppSpacing.md),
              DashboardStatsSection(start: start, end: end, preset: preset),
              const SizedBox(height: AppSpacing.md),
              const AppSection(
                header: AppSectionHeader(title: 'Discovery'),
                child: DiscoverySection(),
              ),
              SizedBox(height: AppChrome.shellScrollClearance(context)),
            ],
          ),
        ),
      ),
    );
  }
}
