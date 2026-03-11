import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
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
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class TrashScreen extends HookWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final haptics = getIt<HapticsService>();
    final syncService = getIt<SyncService>();
    final userService = getIt<UserService>();
    final user = useValueListenable(userService.currentUser);

    final deletedFics = useStream(useMemoized(() => db.queryDeleted().watch()));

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
      appBar: AppBar(title: const Text('Trash')),
      body: deletedFics.connectionState == .waiting
          ? const CircularProgressIndicator().toCenter()
          : fics.isEmpty
          ? _EmptyDeletedState().paddingLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
            )
          : Column(
              children: [
                _TrashBatchActionsCard(
                  count: fics.length,
                  onRestoreAll: restoreAll,
                  onClearAll: clearAll,
                ).paddingAll(AppSpacing.lg),
                ListView.builder(
                  padding: const .fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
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
                ).expanded(),
              ],
            ),
    );
  }
}

class _EmptyDeletedState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: .circular(AppRadius.xl + AppSpacing.xs),
        border: Border.all(color: context.outline.alphaPercent(10)),
      ),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: context.primary.alphaPercent(10), shape: .circle),
            child: Icon(Icons.restore_from_trash_rounded, color: context.primary, size: 32),
          ),
          Text(
            'Trash is empty',
            style: context.headlineSmall?.copyWith(fontWeight: .w800),
          ).paddingOnly(top: AppSpacing.lg + AppSpacing.xxs),
          Text(
            'Deleted fics will appear here until you restore them or clear them permanently.',
            textAlign: .center,
            style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant, height: 1.45),
          ).paddingOnly(top: AppSpacing.sm).paddingHorizontal(AppSpacing.lg + AppSpacing.xs),
        ],
      ).paddingAll(AppSpacing.xl + AppSpacing.xs),
    );
  }
}

class _TrashBatchActionsCard extends StatelessWidget {
  final int count;
  final VoidCallback onRestoreAll;
  final VoidCallback onClearAll;

  const _TrashBatchActionsCard({
    required this.count,
    required this.onRestoreAll,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(10)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.error.alphaPercent(10),
                  borderRadius: .circular(AppRadius.md),
                ),
                child: Icon(Icons.delete_sweep_rounded, color: context.error).toCenter(),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text('Batch Actions', style: context.titleMedium?.copyWith(fontWeight: .w700)),
                  Text(
                    '$count deleted ${count == 1 ? 'fic' : 'fics'}',
                    style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                  ),
                ],
              ).expanded(),
            ],
          ).paddingOnly(bottom: AppSpacing.lg),
          Row(
            children: [
              FilledButton.icon(
                onPressed: onRestoreAll,
                icon: const Icon(Icons.settings_backup_restore_rounded),
                label: const Text('Restore All'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: .circular(AppRadius.md),
                    side: BorderSide(color: context.outline.alphaPercent(10)),
                  ),
                ),
              ).expanded(),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                onPressed: onClearAll,
                style: FilledButton.styleFrom(
                  backgroundColor: context.error,
                  foregroundColor: context.onError,
                  shape: RoundedRectangleBorder(
                    borderRadius: .circular(AppRadius.md),
                    side: BorderSide(color: context.outline.alphaPercent(10)),
                  ),
                ),
                icon: const Icon(Icons.delete_sweep_rounded),
                label: const Text('Clear All'),
              ).expanded(),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
