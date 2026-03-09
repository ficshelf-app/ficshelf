import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

@RoutePage()
class ShelfManagementScreen extends HookWidget {
  const ShelfManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shelvesDao = getIt<ShelvesDao>();
    final bottomContentPadding = MediaQuery.of(context).padding.bottom + 28.0;
    final shelvesStream = useMemoized(() => shelvesDao.getAllShelves().watch());
    final shelvesSnapshot = useStream(shelvesStream);

    Future<void> showAddEditDialog([Shelf? shelf]) async {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => ShelfEditDialog(shelf: shelf),
      );

      if (result != null) {
        if (shelf == null) {
          await shelvesDao.createShelf(
            ShelfCompanion(
              name: Value(result['name']),
              description: Value(result['description']),
              color: Value(result['color']),
              icon: Value(result['icon']),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf created');
          }
        } else {
          await shelvesDao.updateShelf(
            ShelfCompanion(
              id: Value(shelf.id),
              name: Value(result['name']),
              description: Value(result['description']),
              color: Value(result['color']),
              icon: Value(result['icon']),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf updated');
          }
        }
      }
    }

    Future<void> deleteShelf(Shelf shelf) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => CustomDialog(
          icon: Icons.delete_outline_rounded,
          title: 'Delete Shelf?',
          body:
              'Are you sure you want to delete "${shelf.name}"? Fics on this shelf will not be deleted.',
          primaryActionLabel: 'Delete',
          primaryActionIcon: Icons.delete_forever_rounded,
          onPrimaryAction: () => Navigator.pop(context, true),
          secondaryActionLabel: 'Cancel',
          onSecondaryAction: () => Navigator.pop(context, false),
          isDestructive: true,
        ),
      );

      if (confirmed == true) {
        await shelvesDao.deleteShelf(shelf.id);
        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Shelf deleted');
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Shelves')),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: bottomContentPadding),
            child: Column(
              crossAxisAlignment: .stretch,
              children: AnimateList(
                interval: 100.ms,
                effects: [
                  const FadeEffect(duration: Duration(milliseconds: 400)),
                  const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
                ],
                children: [
                  AppSection(
                    header: const AppSectionHeader(
                      title: "Shelves",
                      subtitle: "Organize your fics into custom categories",
                    ),
                    child: shelvesSnapshot.hasData
                        ? Column(
                            children: [
                              if (shelvesSnapshot.data!.isEmpty)
                                const Center(
                                  child: Text('No shelves created yet.'),
                                ).paddingOnly(top: 20, bottom: 20)
                              else
                                ...shelvesSnapshot.data!.map((shelf) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: context.surfaceContainerLow,
                                      borderRadius: .circular(12),
                                      border: Border.all(color: context.outline.alphaPercent(10)),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      borderRadius: .circular(12),
                                      child: InkWell(
                                        borderRadius: .circular(12),
                                        onTap: () => showAddEditDialog(shelf),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const .all(10),
                                              decoration: BoxDecoration(
                                                color: ShelfColors.parseColor(
                                                  shelf.color,
                                                )?.alphaPercent(10),
                                                shape: .circle,
                                              ),
                                              child: Icon(
                                                ShelfIcons.getIcon(shelf.icon),
                                                color: ShelfColors.parseColor(shelf.color),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Column(
                                              crossAxisAlignment: .start,
                                              children: [
                                                Text(
                                                  shelf.name,
                                                  style: context.titleMedium?.copyWith(
                                                    fontWeight: .w600,
                                                  ),
                                                ),
                                                if (shelf.description != null &&
                                                    shelf.description!.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    shelf.description!,
                                                    style: context.bodySmall?.copyWith(
                                                      color: context.onSurfaceVariant,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: .ellipsis,
                                                  ),
                                                ],
                                              ],
                                            ).expanded(),
                                            Row(
                                              mainAxisSize: .min,
                                              children: [
                                                IconButton(
                                                  icon: const Icon(Icons.edit_rounded, size: 20),
                                                  onPressed: () => showAddEditDialog(shelf),
                                                  style: IconButton.styleFrom(
                                                    foregroundColor: context.onSurfaceVariant,
                                                    padding: const .all(8),
                                                    minimumSize: const Size(32, 32),
                                                    visualDensity: .compact,
                                                  ),
                                                  tooltip: 'Edit',
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  icon: Icon(
                                                    Icons.delete_rounded,
                                                    size: 20,
                                                    color: context.error,
                                                  ),
                                                  onPressed: () => deleteShelf(shelf),
                                                  style: IconButton.styleFrom(
                                                    foregroundColor: context.error,
                                                    padding: const .all(8),
                                                    minimumSize: const Size(32, 32),
                                                    visualDensity: .compact,
                                                    backgroundColor: context.error.alphaPercent(10),
                                                  ),
                                                  tooltip: 'Delete',
                                                ),
                                              ],
                                            ),
                                          ],
                                        ).paddingAll(12),
                                      ),
                                    ),
                                  ).paddingOnly(bottom: 8).paddingHorizontal(12);
                                }),
                            ],
                          )
                        : const Center(
                            child: CircularProgressIndicator(),
                          ).paddingOnly(top: 20, bottom: 20),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingDock(
              children: [
                FloatingDockButton(
                  label: 'Add New Shelf',
                  icon: Icons.add_rounded,
                  onPressed: () => showAddEditDialog(),
                  color: context.primary,
                ),
              ],
            ).paddingAll(24.0),
          ),
        ],
      ),
    );
  }
}
