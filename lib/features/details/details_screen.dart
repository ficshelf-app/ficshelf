import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/floating_toolbar.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:ficshelf/features/details/use_details_controller.dart';
import 'package:ficshelf/features/details/widgets/details_metadata_section.dart';
import 'package:ficshelf/features/details/widgets/details_quick_stats.dart';
import 'package:ficshelf/features/details/widgets/details_reading_hub.dart';
import 'package:ficshelf/features/details/widgets/details_sliver_hero.dart';
import 'package:ficshelf/features/details/widgets/details_synopsis_section.dart';
import 'package:ficshelf/features/details/widgets/details_tag_cloud.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  const new({@PathParam() required this.ficId, this.initialFic, this.onClose, super.key});
  final String ficId;
  final Fic? initialFic;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final controller = useDetailsController(
      ficId: ficId,
      initialFic: initialFic,
      onDeleted: onClose,
    );
    final embedded = onClose != null;
    final scheme = M3ETheme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      backgroundColor: embedded ? scheme.surfaceContainerLow : null,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          DetailsSliverHero(
            isLoading: controller.isLoading,
            fic: controller.fic,
            shelves: controller.shelves,
            manageShelves: controller.onManageShelves,
            onOpenSource: controller.onOpenSource,
            update: controller.unseenUpdate,
            onClose: onClose,
          ),
          SliverToBoxAdapter(
            child: ReadingColumn(
              child: Padding(
                padding: EdgeInsets.only(
                  top: AppSpacing.md,
                  bottom: AppChrome.toolbarScrollClearance(context),
                ),
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    DetailsQuickStats(isLoading: controller.isLoading, fic: controller.fic),
                    Column(
                      crossAxisAlignment: .stretch,
                      spacing: AppSpacing.xl,
                      children: [
                        DetailsReadingHub(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                          onRatingChanged: controller.onRatingChanged,
                          onFinishedDateChanged: controller.onFinishedDateChanged,
                          onReviewSaved: controller.onReviewSaved,
                        ).paddingHorizontal(AppSpacing.lg),
                        DetailsSynopsisSection(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                        ),
                        DetailsTagCloud(
                          isLoading: controller.isLoading,
                          tags: controller.tags,
                          pairings: controller.pairings,
                          fandoms: controller.fandoms,
                          characters: controller.characters,
                          onTagTapped: controller.onTagTapped,
                        ),
                        DetailsMetadataSection(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                          onOpenSource: controller.onOpenSource,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: FloatingToolbar(
        isReady: controller.isPageReady,
        actions: [
          if (controller.canDownload)
            M3EToolbarAction(
              icon: M3EIcons.download_rounded,
              label: 'Download ebook',
              onPressed: controller.onDownload,
              color: scheme.primary,
              active: true,
            ),
          M3EToolbarAction(
            icon: M3EIcons.edit_rounded,
            label: 'Edit',
            onPressed: controller.onEditFic,
          ),
        ],
      ),
    );
  }
}
