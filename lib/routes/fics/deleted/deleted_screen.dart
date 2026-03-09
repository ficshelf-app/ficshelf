import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class DeletedScreen extends HookWidget {
  const DeletedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final haptics = getIt<HapticsService>();
    final syncService = getIt<SyncService>();
    final userService = getIt<UserService>();
    final user = useValueListenable(userService.currentUser);
    final dockBottomPadding = MediaQuery.of(context).padding.bottom + AppSpacing.md;
    final bottomContentPadding = dockBottomPadding + 84.0;

    final deletedFics = useStream(useMemoized(() => db.getDeleted().watch()));

    Future<void> restoreFic(Fic fic) async {
      await db.restoreFic(fic.id);
      await haptics.medium();
      if (!context.mounted) return;
      AppNotifications.showSuccess(context, 'Restored "${fic.title}"');
    }

    Future<void> permanentlyDeleteFic(Fic fic) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => CustomDialog(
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
        await haptics.heavy();
        if (user?.isOnline == true) {
          await syncService.permanentlyDeleteFic(fic.id);
        } else {
          await db.permanentlyDeleteFic(fic.id);
        }

        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Permanently deleted "${fic.title}"');
        }
      }
    }

    Future<void> restoreAll() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => CustomDialog(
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
        await haptics.medium();

        if (context.mounted) {
          AppNotifications.showSuccess(context, 'All deleted fics restored');
        }
      }
    }

    Future<void> clearAll() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => CustomDialog(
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
        await haptics.heavy();
        if (user?.isOnline == true) {
          await syncService.permanentlyDeleteAllDeleted();
        } else {
          await db.permanentlyDeleteAllDeleted();
        }

        if (context.mounted) {
          AppNotifications.showSuccess(context, 'All deleted fics cleared');
        }
      }
    }

    final fics = deletedFics.data ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Deleted Fics')),
      body: deletedFics.connectionState == .waiting
          ? const CircularProgressIndicator().toCenter()
          : fics.isEmpty
          ? Column(
              mainAxisAlignment: .center,
              children: [
                Icon(Icons.restore_from_trash_outlined, size: 64, color: context.outline)
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .shimmer(duration: 1.5.seconds, color: context.primary.alphaPercent(16))
                    .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'No deleted fics found',
                  style: context.titleLarge?.copyWith(color: context.onSurfaceVariant),
                ).animate().fadeIn(delay: 200.ms),
              ],
            ).toCenter()
          : Stack(
              children: [
                ListView.builder(
                  padding: .fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    bottomContentPadding,
                  ),
                  itemCount: fics.length,
                  itemBuilder: (context, index) {
                    final fic = fics[index];
                    return Card(
                      margin: const .only(bottom: AppSpacing.sm),
                      child: ListTile(
                        title: Text(fic.title, maxLines: 2, overflow: .ellipsis).bold(),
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
                Align(
                  alignment: .bottomCenter,
                  child: FloatingDock(
                    children: [
                      FloatingDockButton(
                        label: 'Restore All',
                        icon: Icons.settings_backup_restore_rounded,
                        onPressed: restoreAll,
                        color: context.primary,
                      ),
                      FloatingDockButton(
                        label: 'Clear All',
                        icon: Icons.delete_sweep_rounded,
                        onPressed: clearAll,
                        color: context.error,
                        glowColor: context.error.alphaPercent(40),
                      ),
                    ],
                  ).paddingLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, dockBottomPadding),
                ),
              ],
            ),
    );
  }
}
