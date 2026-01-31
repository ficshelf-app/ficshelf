import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/modern_dialog.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class DeletedFicsScreen extends HookWidget {
  const DeletedFicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final syncService = getIt<SyncService>();
    final userService = getIt<UserService>();
    final user = useValueListenable(userService.currentUser);

    final deletedFics = useStream(useMemoized(() => db.getDeleted().watch()));

    Future<void> restoreFic(Fic fic) async {
      await db.restoreFic(fic.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restored "${fic.title}"')));
      }
    }

    Future<void> permanentlyDeleteFic(Fic fic) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => ModernDialog(
          icon: Icons.delete_forever_rounded,
          title: 'Permanently Delete?',
          body:
              'Are you sure you want to permanently delete "${fic.title}" by ${fic.author}?\n\nThis action cannot be undone.',
          primaryActionLabel: 'Delete Permanently',
          primaryActionIcon: Icons.delete_forever_outlined,
          onPrimaryAction: () => Navigator.of(context).pop(true),
          onSecondaryAction: () => Navigator.of(context).pop(false),
          isDestructive: true,
        ),
      );

      if (confirmed == true && context.mounted) {
        if (user?.isOnline == true) {
          await syncService.permanentlyDeleteFic(fic.id);
        } else {
          await db.permanentlyDeleteFic(fic.id);
        }

        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Permanently deleted "${fic.title}"')));
        }
      }
    }

    Future<void> restoreAll() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => ModernDialog(
          icon: Icons.settings_backup_restore_rounded,
          title: 'Restore All Fics?',
          body: 'Are you sure you want to restore all fics from the trash?',
          primaryActionLabel: 'Restore All',
          primaryActionIcon: Icons.restore_rounded,
          onPrimaryAction: () => Navigator.of(context).pop(true),
          onSecondaryAction: () => Navigator.of(context).pop(false),
          isDestructive: false,
        ),
      );

      if (confirmed == true) {
        await db.restoreAllDeleted();

        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('All deleted fics restored')));
        }
      }
    }

    Future<void> clearAll() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => ModernDialog(
          icon: Icons.delete_sweep_rounded,
          title: 'Clear All Deleted?',
          body:
              'This will permanently delete ${deletedFics.data?.length ?? 0} fics. This action cannot be undone.',
          primaryActionLabel: 'Clear Everything',
          primaryActionIcon: Icons.auto_delete_outlined,
          onPrimaryAction: () => Navigator.of(context).pop(true),
          onSecondaryAction: () => Navigator.of(context).pop(false),
          isDestructive: true,
        ),
      );

      if (confirmed == true && context.mounted) {
        if (user?.isOnline == true) {
          await syncService.permanentlyDeleteAllDeleted();
        } else {
          await db.permanentlyDeleteAllDeleted();
        }

        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('All deleted fics cleared')));
        }
      }
    }

    final fics = deletedFics.data ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deleted Fics'),
        centerTitle: false,
        actions: fics.isNotEmpty
            ? [
                IconButton(
                  icon: const Icon(Icons.restore),
                  tooltip: 'Restore All',
                  onPressed: restoreAll,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_forever),
                  tooltip: 'Clear All',
                  onPressed: clearAll,
                ),
              ]
            : [const SizedBox.shrink()],
      ),
      body: deletedFics.connectionState == .waiting
          ? const Center(child: CircularProgressIndicator())
          : fics.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: .center,
                children: [
                  Icon(Icons.restore_from_trash_outlined, size: 64, color: context.outline)
                      .animate(onPlay: (c) => c.repeat())
                      .shimmer(duration: 1.5.seconds, color: context.primary.withAlpha(40))
                      .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
                  const SizedBox(height: 16),
                  Text(
                    'No deleted fics found',
                    style: context.titleLarge?.copyWith(color: context.onSurfaceVariant),
                  ).animate().fadeIn(delay: 200.ms),
                ],
              ),
            )
          : ListView.builder(
              padding: const .all(16),
              itemCount: fics.length,
              itemBuilder: (context, index) {
                final fic = fics[index];
                return Card(
                  margin: const .only(bottom: 8),
                  child: ListTile(
                    title: Text(fic.title, maxLines: 2, overflow: .ellipsis),
                    subtitle: Text('by ${fic.author}', maxLines: 1, overflow: .ellipsis),
                    trailing: Row(
                      mainAxisSize: .min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.restore),
                          tooltip: 'Restore',
                          onPressed: () => restoreFic(fic),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_forever),
                          tooltip: 'Permanently Delete',
                          color: context.error,
                          onPressed: () => permanentlyDeleteFic(fic),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
