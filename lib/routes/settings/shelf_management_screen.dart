import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/shelf_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/routes/settings/components/settings_tile.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

@RoutePage()
class ShelfManagementScreen extends HookWidget {
  const ShelfManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shelfService = getIt<ShelfService>();
    final shelvesStream = useMemoized(() => shelfService.watchShelves().watch());
    final shelvesSnapshot = useStream(shelvesStream);

    Future<void> showAddEditDialog([Shelf? shelf]) async {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => ShelfEditDialog(shelf: shelf),
      );

      if (result != null) {
        if (shelf == null) {
          await shelfService.createShelf(
            name: result['name'],
            description: result['description'],
            color: result['color'],
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf created');
          }
        } else {
          await shelfService.updateShelf(
            id: shelf.id,
            name: result['name'],
            description: result['description'],
            color: result['color'],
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
        builder: (context) => AlertDialog(
          title: const Text('Delete Shelf?'),
          content: Text(
            'Are you sure you want to delete "${shelf.name}"? Fics on this shelf will not be deleted.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: context.error),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await shelfService.deleteShelf(shelf.id);
        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Shelf deleted');
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Shelves')),
      body: SingleChildScrollView(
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
                            ...shelvesSnapshot.data!.asMap().entries.map((entry) {
                              final index = entry.key;
                              final shelf = entry.value;
                              final isTop = index == 0;
                              final isBottom = index == shelvesSnapshot.data!.length - 1;

                              return Padding(
                                padding: .only(bottom: isBottom ? 0 : 2),
                                child: SettingsTile(
                                  isTop: isTop,
                                  isBottom: isBottom,
                                  leading: Icon(
                                    Icons.folder_special_rounded,
                                    color: ShelfUtils.parseColor(shelf.color),
                                  ),
                                  title: shelf.name,
                                  subtitle: shelf.description,
                                  trailing: PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert_rounded),
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        showAddEditDialog(shelf);
                                      } else if (value == 'delete') {
                                        deleteShelf(shelf);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: ListTile(
                                          leading: Icon(Icons.edit_rounded),
                                          title: Text('Edit'),
                                          contentPadding: EdgeInsets.zero,
                                          visualDensity: .compact,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: ListTile(
                                          leading: Icon(Icons.delete_rounded, color: context.error),
                                          title: Text(
                                            'Delete',
                                            style: TextStyle(color: context.error),
                                          ),
                                          contentPadding: EdgeInsets.zero,
                                          visualDensity: .compact,
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () => showAddEditDialog(shelf),
                                ),
                              );
                            }),
                        ],
                      )
                    : const Center(
                        child: CircularProgressIndicator(),
                      ).paddingOnly(top: 20, bottom: 20),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const .symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: () => showAddEditDialog(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add New Shelf'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
