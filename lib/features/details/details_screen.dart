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

const _routeArrivedProgress = 0.8;
const _routeArrivedFallback = Duration(milliseconds: 700);

@RoutePage()
class DetailsScreen extends HookWidget {
  const new({@PathParam() required this.ficId, this.initialFic, super.key});
  final String ficId;
  final Fic? initialFic;

  @override
  Widget build(BuildContext context) {
    final controller = useDetailsController(ficId: ficId, initialFic: initialFic);
    final hasRouteArrived = _useRouteArrived();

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
                        onFinishedDateChanged: controller.onFinishedDateChanged,
                        onReviewSaved: controller.onReviewSaved,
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
        isReady: controller.isPageReady && hasRouteArrived,
        actions: [
          if (controller.canDownload)
            M3EToolbarAction(
              icon: M3EIcons.download_rounded,
              label: 'Download ebook',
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

bool _useRouteArrived() {
  final animation = ModalRoute.of(useContext())?.animation;
  final hasArrived = useState(animation == null);
  useEffect(() {
    if (animation == null) return null;
    void onTick() {
      if (animation.value >= _routeArrivedProgress) hasArrived.value = true;
    }

    animation.addListener(onTick);
    final fallback = Timer(_routeArrivedFallback, () => hasArrived.value = true);
    return () {
      animation.removeListener(onTick);
      fallback.cancel();
    };
  }, [animation]);
  return hasArrived.value;
}
