import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/dashboard/use_dashboard_controller.dart';
import 'package:ficshelf/features/dashboard/use_discovery.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_milestones_card.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_shelves_section.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Reading + Shelves / Statistics + Milestones / dual Discovery columns.
class DashboardColumns extends StatelessWidget {
  const new({
    required this.banners,
    required this.reading,
    required this.stats,
    required this.shelves,
    required this.milestoneProgress,
    this.onViewAllReading,
    super.key,
  });

  final List<Widget> banners;
  final List<Fic> reading;
  final Widget stats;
  final List<ShelfWithStats> shelves;
  final MilestoneProgress? milestoneProgress;
  final VoidCallback? onViewAllReading;

  @override
  Widget build(BuildContext context) {
    final readingColumn = reading.isEmpty
        ? null
        : AppSection(
            header: AppSectionHeader(
              title: 'Currently reading',
              action: reading.length <= 5 || onViewAllReading == null
                  ? null
                  : M3EChip(
                      type: .filter,
                      elevated: true,
                      label: 'View all',
                      onPressed: onViewAllReading,
                    ),
            ),
            child: Column(
              spacing: AppSpacing.xs,
              children: [
                for (final fic in reading.take(5))
                  QuickUpdateSection(key: ValueKey(fic.id), fic: fic),
              ],
            ).paddingSymmetric(horizontal: AppSpacing.xs),
          );
    final shelvesSection = DashboardShelvesSection(shelves);
    final milestonesCard = switch (milestoneProgress) {
      final progress? => DashboardMilestonesCard(progress),
      null => null,
    };
    const discoveryColumns = _DashboardDiscoveryColumns();
    Widget scroll(List<Widget> children) => SingleChildScrollView(
      padding: .only(bottom: AppChrome.shellScrollClearance(context)),
      child: Column(crossAxisAlignment: .stretch, spacing: AppSpacing.md, children: children),
    );

    return Align(
      alignment: .topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1440),
        child: Padding(
          padding: const .symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              ...banners,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final threeCols = readingColumn != null && constraints.maxWidth >= 1140;
                    return Row(
                      crossAxisAlignment: .start,
                      spacing: AppSpacing.sm,
                      children: [
                        if (readingColumn != null)
                          Expanded(
                            child: scroll([
                              readingColumn,
                              if (!threeCols) ...[stats, ?milestonesCard],
                              shelvesSection,
                            ]),
                          )
                        else
                          Expanded(child: scroll([stats, ?milestonesCard, shelvesSection])),
                        if (threeCols) Expanded(child: scroll([stats, ?milestonesCard])),
                        Expanded(child: scroll([discoveryColumns])),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardDiscoveryColumns extends HookWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final discovery = useDiscovery();
    if (discovery.error != null) {
      return AppSection(
        header: const AppSectionHeader(title: 'Discovery'),
        child: AppStateView.error(
          title: "Couldn't load these fics",
          message: userMessage(discovery.error),
          onRetry: discovery.onRetry,
          compact: true,
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.md,
      children: [
        AppSection(
          header: const AppSectionHeader(title: 'Just added'),
          child: DiscoveryList(
            fics: discovery.latest,
            isLoading: discovery.isLoading,
            onSeeAll: () => context.router.navigate(LibraryRoute(status: ReadStatus.unread.value)),
          ),
        ),
        AppSection(
          header: const AppSectionHeader(title: 'Recently finished'),
          child: DiscoveryList(
            fics: discovery.finished,
            isLoading: discovery.isLoading,
            onSeeAll: () =>
                context.router.navigate(LibraryRoute(status: ReadStatus.finished.value)),
          ),
        ),
      ],
    );
  }
}
