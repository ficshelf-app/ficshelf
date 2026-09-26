import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/read_progress_control.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:ficshelf/features/details/use_details_controller.dart';
import 'package:ficshelf/features/details/widgets/details_header_section.dart';
import 'package:ficshelf/features/details/widgets/details_metadata_section.dart';
import 'package:ficshelf/features/details/widgets/details_review_section.dart';
import 'package:ficshelf/features/details/widgets/details_summary_section.dart';
import 'package:ficshelf/features/details/widgets/details_tags_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  final String ficId;

  const DetailsScreen({super.key, @PathParam() required this.ficId});

  @override
  Widget build(BuildContext context) {
    final controller = useDetailsController(ficId: ficId);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: .only(bottom: MediaQuery.paddingOf(context).bottom + 76),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: .stretch,
          children: AnimateList(
            interval: 50.ms,
            effects: [
              const FadeEffect(duration: Duration(milliseconds: 400)),
              const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
            ],
            children: [
              DetailsHeaderSection(
                isLoading: controller.isLoading,
                fic: controller.fic,
                shelves: controller.shelves,
                manageShelves: controller.onManageShelves,
              ),
              AppSection(
                header: const AppSectionHeader(title: "Reading Progress"),
                child: controller.isLoading
                    ? const CustomShimmer(
                        height: 32,
                        width: .infinity,
                      ).paddingHorizontal(AppSpacing.md)
                    : ReadProgressControl(fic: controller.fic!).paddingHorizontal(AppSpacing.md),
              ),
              const SizedBox(height: 16),
              DetailsSummarySection(isLoading: controller.isLoading, fic: controller.fic),
              const SizedBox(height: 16),
              DetailsReviewSection(
                isLoading: controller.isLoading,
                fic: controller.fic,
                onRatingChanged: controller.onRatingChanged,
              ),
              const SizedBox(height: 16),
              DetailsTagsSection(
                isLoading: controller.isLoading,
                tags: controller.tags,
                onTagTapped: controller.onTagTapped,
              ),
              const SizedBox(height: 16),
              DetailsMetadataSection(
                isLoading: controller.isLoading,
                fic: controller.fic,
                onOpenSource: controller.onOpenSource,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar:
          Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                ),
                // Height-constrained like the shell bar: the floating
                // toolbar's internal Align otherwise stretches the
                // bottomNavigationBar slot and centers the pill vertically.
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
