import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/shelves/use_shelves_controller.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_browse_card.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class ShelvesScreen extends HookWidget {
  const ShelvesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useShelvesController();
    final snapshot = controller.browseSnapshot;
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + AppChrome.toolbarHeight + AppSpacing.xl;

    Widget body;
    if (snapshot.hasError) {
      body = AppStateView(
        icon: Icons.error_outline_rounded,
        iconColor: context.error,
        title: 'Unable to load shelves',
        message: 'Unable to load shelves right now.',
      );
    } else if (!snapshot.hasData) {
      body = const M3EProgressIndicator.circular().toCenter();
    } else if (snapshot.data!.isEmpty) {
      body = AppStateView(
        icon: Icons.shelves,
        title: 'No shelves yet',
        message: 'Create a shelf to group fics into favorites, moods, or reading projects.',
        action: M3EButton.filled(
          icon: const Icon(M3EIcons.add),
          label: const Text('Add Shelf'),
          onPressed: () => controller.onOpenShelfDialog(),
        ),
      ).paddingLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, bottomInset);
    } else {
      final shelves = snapshot.data!;
      body = ListView.separated(
        padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, bottomInset),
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

    return Scaffold(
      appBar: M3EAppBar.top(
        automaticallyImplyLeading: false,
        leading: const ShellDrawerButton(),
        title: const Text('Shelves'),
        actions: [
          M3EIconButton(
            icon: const Icon(M3EIcons.add),
            tooltip: 'Add Shelf',
            onPressed: () => controller.onOpenShelfDialog(),
            variant: .standard,
          ).paddingOnly(right: AppSpacing.md),
        ],
      ),
      body: body,
    );
  }
}
