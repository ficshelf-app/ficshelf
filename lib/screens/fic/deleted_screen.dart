import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class DeletedFicsScreen extends HookWidget {
  const DeletedFicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = useDb();
    final user = useCurrentUser();
    final syncService = useSyncService();
    final refreshTrigger = useRefreshTrigger();

    final deletedFics = useFuture(useMemoized(() => db.getDeleted(), [refreshTrigger.value]));

    Future<void> restoreFic(Fic fic) async {
      await db.restoreFic(fic.id);
      triggerRefresh();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restored "${fic.title}"')));
      }
    }

    Future<void> permanentlyDeleteFic(Fic fic) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Permanently Delete Fic?'),
          content: Text(
            'This will permanently delete "${fic.title}" by ${fic.author}. This action cannot be undone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirmed == true && context.mounted) {
        if (user.value?.isOnline == true) {
          await syncService.permanentlyDeleteFic(fic.id);
        } else {
          await db.permanentlyDeleteFic(fic.id);
        }
        triggerRefresh();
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
        builder: (context) => AlertDialog(
          title: const Text('Restore All Deleted Fics?'),
          content: Text(
            'This will restore all ${deletedFics.data?.length ?? 0} deleted fics to your library.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore All'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await db.restoreAllDeleted();
        triggerRefresh();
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
        builder: (context) => AlertDialog(
          title: const Text('Clear All Deleted Fics?'),
          content: Text(
            'This will permanently delete ${deletedFics.data?.length ?? 0} fics. This action cannot be undone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
              ),
              child: const Text('Clear All'),
            ),
          ],
        ),
      );

      if (confirmed == true && context.mounted) {
        if (user.value?.isOnline == true) {
          await syncService.permanentlyDeleteAllDeleted();
        } else {
          await db.permanentlyDeleteAllDeleted();
        }
        triggerRefresh();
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
                  Icon(Icons.restore_from_trash_outlined, size: 64, color: context.outline),
                  const SizedBox(height: 16),
                  Text(
                    'No deleted fics found',
                    style: context.titleLarge?.copyWith(color: context.onSurfaceVariant),
                  ),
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
