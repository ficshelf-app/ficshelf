import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/floating_toolbar.dart';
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

const _routeSettleFallback = Duration(milliseconds: 700);

@RoutePage()
class DetailsScreen extends HookWidget {
  const new({@PathParam() required this.ficId, this.initialFic, super.key});
  final String ficId;
  final Fic? initialFic;

  @override
  Widget build(BuildContext context) {
    final controller = useDetailsController(ficId: ficId, initialFic: initialFic);
    final isRouteSettled = _useRouteSettled();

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
            update: controller.unseenUpdate,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.md,
                bottom: AppChrome.shellScrollClearance(context),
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
                      ).paddingHorizontal(AppSpacing.lg),
                      DetailsSynopsisSection(isLoading: controller.isLoading, fic: controller.fic),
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
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: FloatingToolbar(
        isReady: controller.isPageReady && isRouteSettled,
        actions: [
          if (controller.canDownload)
            M3EToolbarAction(
              icon: M3EIcons.download_rounded,
              label: 'Download eBook',
              onPressed: controller.onDownload,
              color: M3ETheme.of(context).colorScheme.primary,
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

bool _useRouteSettled() {
  final animation = ModalRoute.of(useContext())?.animation;
  final isSettled = useState(animation == null);
  useEffect(() {
    if (animation == null) return null;
    void onStatus(AnimationStatus status) {
      if (status == .completed) isSettled.value = true;
    }

    animation.addStatusListener(onStatus);
    final fallback = Timer(_routeSettleFallback, () => isSettled.value = true);
    return () {
      animation.removeStatusListener(onStatus);
      fallback.cancel();
    };
  }, [animation]);
  return isSettled.value;
}
