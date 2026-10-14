import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/details/use_details_controller.dart';
import 'package:ficshelf/features/details/widgets/details_metadata_section.dart';
import 'package:ficshelf/features/details/widgets/details_quick_stats.dart';
import 'package:ficshelf/features/details/widgets/details_reading_hub.dart';
import 'package:ficshelf/features/details/widgets/details_sliver_hero.dart';
import 'package:ficshelf/features/details/widgets/details_synopsis_section.dart';
import 'package:ficshelf/features/details/widgets/details_tag_cloud.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  final String ficId;

  const DetailsScreen({super.key, @PathParam() required this.ficId});

  @override
  Widget build(BuildContext context) {
    final controller = useDetailsController(ficId: ficId);

    return Scaffold(
      extendBody: true,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          DetailsSliverHero(
            isLoading: controller.isLoading,
            fic: controller.fic,
            shelves: controller.shelves,
            manageShelves: controller.onManageShelves,
            onOpenSource: controller.onOpenSource,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.md,
                bottom: MediaQuery.paddingOf(context).bottom + 76,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.lg,
                children: [
                  DetailsQuickStats(isLoading: controller.isLoading, fic: controller.fic),
                  Padding(
                    padding: const .symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      spacing: AppSpacing.xl,
                      children: [
                        DetailsReadingHub(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                          onRatingChanged: controller.onRatingChanged,
                        ),
                        DetailsSynopsisSection(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                        ),
                        DetailsTagCloud(
                          isLoading: controller.isLoading,
                          tags: controller.tags,
                          onTagTapped: controller.onTagTapped,
                        ),
                        DetailsMetadataSection(
                          isLoading: controller.isLoading,
                          fic: controller.fic,
                          onOpenSource: controller.onOpenSource,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                ),
                child: SizedBox(
                  height: AppChrome.toolbarHeight,
                  child: Align(
                    alignment: .bottomCenter,
                    child: M3EToolbar(
                      labelMode: .always,
                      actions: [
                        if (controller.canDownload)
                          M3EToolbarAction(
                            icon: M3EIcons.download_rounded,
                            label: 'Download eBook',
                            onPressed: controller.onDownload,
                            color: context.tertiary,
                            active: true,
                          ),
                        M3EToolbarAction(
                          icon: M3EIcons.edit_rounded,
                          label: 'Edit',
                          onPressed: controller.onEditFic,
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .animate(target: controller.isPageReady ? 1 : 0)
              .fadeIn(begin: 0, duration: 220.ms)
              .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack),
    );
  }
}
