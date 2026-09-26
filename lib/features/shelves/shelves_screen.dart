import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/shelves/use_shelves_controller.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_browse_card.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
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
      body = const M3EProgressIndicator.circular().toCenter();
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
        padding: .only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.sm),
        child: M3ECardList(
          itemCount: shelves.length,
          gap: AppSpacing.sm,
          color: M3ETheme.of(context).colorScheme.surfaceContainerLow,
          margin: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          padding: EdgeInsets.zero,
          onTap: (index) => controller.onOpenShelf(shelves[index].stats.shelf),
          semanticLabelBuilder: (index) => shelves[index].stats.shelf.name,
          itemBuilder: (context, index) => ShelfBrowseCard(
            shelfData: shelves[index],
            onEdit: () => controller.onOpenShelfDialog(shelves[index].stats.shelf),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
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
