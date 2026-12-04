import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/shelves/use_shelves_controller.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_browse_card.dart';
import 'package:ficshelf/features/shelves/widgets/shelves_grid.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class ShelvesScreen extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useShelvesController();
    final snapshot = controller.browseSnapshot;
    final bottomInset = AppChrome.shellScrollClearance(context);

    Widget body;
    if (snapshot.hasError) {
      body = AppStateView.error(
        title: "Couldn't load shelves",
        message: userMessage(snapshot.error),
        onRetry: controller.onRetry,
      );
    } else if (!snapshot.hasData) {
      body = isWide(context)
          ? const ShelvesGrid(
              children: [_ShelfCardShimmer(), _ShelfCardShimmer(), _ShelfCardShimmer()],
            )
          : ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              padding: const .all(AppSpacing.sm),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, _) => const _ShelfCardShimmer(),
            );
    } else if (snapshot.data!.isEmpty) {
      body = AppStateView(
        icon: M3EIcons.shelves,
        title: 'No shelves yet',
        message: 'Create a shelf to group fics into favorites, moods, or reading projects.',
        action: M3EButton.filled(
          icon: const Icon(M3EIcons.add),
          label: const Text('Add shelf'),
          onPressed: controller.onOpenShelfDialog,
        ),
      ).paddingLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, bottomInset);
    } else if (isWide(context)) {
      body = ShelvesGrid(
        children: [
          for (final shelfData in snapshot.data!)
            ShelfBrowseCard(
              shelfData: shelfData,
              onTap: () => controller.onOpenShelf(shelfData.stats.shelf),
              onEdit: () => controller.onOpenShelfDialog(shelfData.stats.shelf),
            ),
        ],
      );
    } else {
      final shelves = snapshot.data!;
      body = ListView.separated(
        padding: EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, bottomInset),
        itemCount: shelves.length,
        separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          final shelfData = shelves[index];
          return ShelfBrowseCard(
            shelfData: shelfData,
            onTap: () => controller.onOpenShelf(shelfData.stats.shelf),
            onEdit: () => controller.onOpenShelfDialog(shelfData.stats.shelf),
          );
        },
      );
    }

    final rail = showsRail(context);
    return Scaffold(
      appBar: M3EAppBar.top(
        leading: shellDrawerLeading(context),
        title: const Text('Shelves'),
        actions: [
          if (rail)
            M3EButton.tonal(
              size: M3EButtonSize.xs,
              icon: const Icon(M3EIcons.add),
              label: const Text('Add shelf'),
              onPressed: controller.onOpenShelfDialog,
            ).paddingOnly(right: AppSpacing.md)
          else
            M3EIconButton(
              icon: const Icon(M3EIcons.add),
              tooltip: 'Add shelf',
              onPressed: controller.onOpenShelfDialog,
              variant: .standard,
            ).paddingOnly(right: AppSpacing.md),
        ],
      ),
      body: body,
    );
  }
}

class _ShelfCardShimmer extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return M3ECard(
      variant: .filled,
      color: M3ETheme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: .circular(AppRadius.lg),
      padding: const .all(AppSpacing.md),
      child: const Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.sm,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              CustomShimmer(height: 44, width: 44, radius: AppRadius.md),
              CustomShimmer(height: 18, width: 140),
            ],
          ),
          CustomShimmer(height: 96, width: .infinity),
          CustomShimmer(height: 14, width: 180),
        ],
      ),
    );
  }
}
