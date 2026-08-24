import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/shelves/use_shelves_controller.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_browse_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class ShelvesScreen extends HookWidget {
  const ShelvesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useShelvesController();
    final snapshot = controller.browseSnapshot;

    Widget body;
    if (snapshot.hasError) {
      body = AppStateView(
        icon: Icons.error_outline_rounded,
        iconColor: context.error,
        title: 'Unable to load shelves',
        message: 'Unable to load shelves right now.',
      );
    } else if (!snapshot.hasData) {
      body = const CircularProgressIndicator().toCenter();
    } else if (snapshot.data!.isEmpty) {
      body =
          const AppStateView(
            icon: Icons.shelves,
            title: 'No shelves yet',
            message: 'Create a shelf to group fics into favorites, moods, or reading projects.',
          ).paddingLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
          );
    } else {
      final shelves = snapshot.data!;
      body = SingleChildScrollView(
        padding: .only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: .stretch,
          children: shelves.indexed.map((entry) {
            final index = entry.$1;
            final shelfData = entry.$2;
            return ShelfBrowseCard(
                  shelfData: shelfData,
                  onTap: () => controller.onOpenShelf(shelfData.stats.shelf),
                  onEdit: () => controller.onOpenShelfDialog(shelfData.stats.shelf),
                )
                .paddingHorizontal(AppSpacing.md)
                .paddingOnly(top: index == 0 ? AppSpacing.md : AppSpacing.sm);
          }).toList(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const ShellDrawerButton(),
        title: const Text('Shelves'),
        actions: [
          IconButton.filledTonal(
            onPressed: () => controller.onOpenShelfDialog(),
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Shelf',
          ).paddingOnly(right: AppSpacing.md),
        ],
      ),
      body: body,
    );
  }
}
