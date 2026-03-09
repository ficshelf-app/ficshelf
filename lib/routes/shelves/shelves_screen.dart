import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' hide Column;

@RoutePage()
class ShelvesScreen extends HookWidget {
  const ShelvesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shelvesDao = getIt<ShelvesDao>();
    final dockBottomPadding = MediaQuery.of(context).padding.bottom + AppSpacing.md;
    final bottomContentPadding = dockBottomPadding + 84.0;
    final browseDataSnapshot = useStream(
      useMemoized(() => shelvesDao.watchShelfBrowseData(), [shelvesDao]),
    );

    Future<void> openShelfDialog([Shelf? shelf]) async {
      final result = await showDialog<ShelfEditDialogResult>(
        context: context,
        builder: (context) => ShelfEditDialog(shelf: shelf),
      );

      if (result == null) {
        return;
      }

      switch (result.action) {
        case .save:
          if (shelf == null) {
            await shelvesDao.createShelf(
              ShelfCompanion(
                name: Value(result.name!),
                description: Value(result.description),
                color: Value(result.color),
                icon: Value(result.icon),
              ),
            );
            if (context.mounted) {
              AppNotifications.showSuccess(context, 'Shelf created');
            }
          } else {
            await shelvesDao.updateShelf(
              ShelfCompanion(
                id: Value(shelf.id),
                name: Value(result.name!),
                description: Value(result.description),
                color: Value(result.color),
                icon: Value(result.icon),
              ),
            );
            if (context.mounted) {
              AppNotifications.showSuccess(context, 'Shelf updated');
            }
          }
        case .delete:
          if (shelf == null) {
            return;
          }
          await shelvesDao.deleteShelf(shelf.id);
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf deleted');
          }
      }
    }

    Widget body;

    if (browseDataSnapshot.hasError) {
      body = Text(
        'Unable to load shelves right now.',
        style: context.bodyLarge?.copyWith(color: context.error),
        textAlign: .center,
      ).paddingAll(AppSpacing.xl).toCenter();
    } else if (!browseDataSnapshot.hasData) {
      body = const CircularProgressIndicator().toCenter();
    } else if (browseDataSnapshot.data!.isEmpty) {
      body = _EmptyShelvesState().paddingSymmetric(
        horizontal: AppSpacing.lg + AppSpacing.xs,
        vertical: AppSpacing.xl,
      );
    } else {
      final shelves = browseDataSnapshot.data!;
      body = SingleChildScrollView(
        padding: .only(bottom: bottomContentPadding),
        child: Column(
          crossAxisAlignment: .stretch,
          children: shelves.indexed.map((entry) {
            final index = entry.$1;
            final shelfData = entry.$2;
            return _ShelfBrowseCard(
                  shelfData: shelfData,
                  onTap: () =>
                      context.router.navigate(LibraryRoute(shelf: shelfData.stats.shelf.id)),
                  onEdit: () => openShelfDialog(shelfData.stats.shelf),
                )
                .paddingHorizontal(AppSpacing.md)
                .paddingOnly(top: index == 0 ? AppSpacing.md : AppSpacing.sm);
          }).toList(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Shelves')),
      body: Stack(
        fit: .expand,
        children: [
          body,
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingDock(
              children: [
                FloatingDockButton(
                  label: 'Add Shelf',
                  icon: Icons.add_rounded,
                  onPressed: () => openShelfDialog(),
                  color: context.primary,
                ),
              ],
            ).paddingLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, dockBottomPadding),
          ),
        ],
      ),
    );
  }
}

class _ShelfBrowseCard extends StatelessWidget {
  final ShelfBrowseData shelfData;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _ShelfBrowseCard({required this.shelfData, required this.onTap, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final shelf = shelfData.stats.shelf;
    final hasDescription = shelf.description != null && shelf.description!.isNotEmpty;
    final shelfColor = ShelfColors.parseColor(shelf.color) ?? context.primary;
    final stats = shelfData.stats;
    final numberFormat = NumberFormat.compact();

    return Material(
      color: context.surfaceContainerLow,
      borderRadius: .circular(AppRadius.lg),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: context.surfaceContainerLow,
            borderRadius: .circular(AppRadius.lg),
            border: Border.all(color: context.outline.alphaPercent(10)),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Row(
                crossAxisAlignment: hasDescription
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: shelfColor.alphaPercent(12), shape: .circle),
                    child: Icon(ShelfIcons.getIcon(shelf.icon), color: shelfColor, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: .start,
                    mainAxisAlignment: hasDescription
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Text(
                        shelf.name,
                        style: context.titleMedium?.copyWith(
                          fontWeight: .w800,
                          color: context.onSurface,
                        ),
                      ),
                      if (shelf.description != null && shelf.description!.isNotEmpty)
                        Text(
                          shelf.description!,
                          style: context.bodySmall?.copyWith(
                            color: context.onSurfaceVariant,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: .ellipsis,
                        ).paddingOnly(top: AppSpacing.xs),
                    ],
                  ).expanded(),
                  IconButton(
                    onPressed: onEdit,
                    tooltip: 'Edit shelf',
                    style: IconButton.styleFrom(
                      foregroundColor: context.onSurfaceVariant,
                      backgroundColor: context.surface,
                      side: BorderSide(color: context.outline.alphaPercent(12)),
                      padding: const .all(10),
                      visualDensity: .compact,
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xxs),
              Container(
                decoration: BoxDecoration(borderRadius: .circular(AppRadius.lg)),
                child: Column(
                  children: [
                    _ShelfPreview(shelfColor: shelfColor, previewFics: shelfData.previewFics),
                    Container(height: 1, color: context.outline.alphaPercent(8)),
                    Column(
                      crossAxisAlignment: .start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.sm,
                          crossAxisAlignment: .center,
                          children: [
                            _ShelfMetaStat(
                              label: 'Fics',
                              value: numberFormat.format(stats.ficCount),
                              icon: Icons.auto_stories_rounded,
                            ),
                            _ShelfMetaStat(
                              label: 'Words',
                              value: numberFormat.format(stats.totalWords),
                              icon: Icons.notes_rounded,
                            ),
                            if (stats.readingCount > 0)
                              _ShelfMetaStat(
                                label: 'Reading',
                                value: numberFormat.format(stats.readingCount),
                                icon: Icons.bookmark_rounded,
                              ),
                          ],
                        ),
                      ],
                    ).paddingSymmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + AppSpacing.xxs,
                    ),
                  ],
                ),
              ),
            ],
          ).paddingAll(AppSpacing.md),
        ),
      ),
    ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.04, curve: Curves.easeOutQuad);
  }
}

class _ShelfMetaStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ShelfMetaStat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, size: 16, color: context.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Text(
          '$label $value',
          style: context.bodySmall?.copyWith(color: context.onSurface, fontWeight: .w700),
        ),
      ],
    );
  }
}

class _ShelfPreview extends StatelessWidget {
  final Color shelfColor;
  final List<Fic> previewFics;

  const _ShelfPreview({required this.shelfColor, required this.previewFics});

  @override
  Widget build(BuildContext context) {
    if (previewFics.isEmpty) {
      return SizedBox(
        height: 176,
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Icon(Icons.menu_book_rounded, color: shelfColor.alphaPercent(75), size: 28),
            Text(
              'No fics on this shelf yet',
              style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
            ).paddingOnly(top: AppSpacing.sm),
          ],
        ),
      );
    }

    return SizedBox(
      height: 176,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [shelfColor.darken(10), shelfColor.darken(28)]),
                borderRadius: .circular(999),
                boxShadow: [
                  BoxShadow(
                    color: shelfColor.alphaPercent(18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final visibleFics = previewFics.take(3).toList();
                final count = visibleFics.length.clamp(1, 3);
                const horizontalPadding = AppSpacing.md;
                const gap = AppSpacing.sm;
                final totalGap = gap * (count - 1);
                final maxWidth =
                    (constraints.maxWidth - (horizontalPadding * 2) - totalGap) / count;
                final coverWidth = maxWidth.clamp(76.0, 102.0);
                final totalWidth = (coverWidth * count) + totalGap;
                final startX = (constraints.maxWidth - totalWidth) / 2;
                final coverHeight = coverWidth * 1.52;

                return Stack(
                  children: visibleFics.indexed.map((entry) {
                    final index = entry.$1;
                    final fic = entry.$2;

                    return Positioned(
                      left: startX + (index * (coverWidth + gap)),
                      bottom: 16,
                      child: FicCover(
                        title: fic.title,
                        author: fic.author,
                        width: coverWidth,
                        height: coverHeight,
                        titleFontSize: AppTypeScale.caption,
                        authorFontSize: AppTypeScale.tiny,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyShelvesState extends StatelessWidget {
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
            child: Icon(Icons.shelves, color: context.primary, size: 32),
          ),
          Text(
            'No shelves yet',
            style: context.headlineSmall?.copyWith(fontWeight: .w800),
          ).paddingOnly(top: AppSpacing.lg + AppSpacing.xxs),
          Text(
            'Create a shelf to group fics into favorites, moods, or reading projects.',
            textAlign: .center,
            style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant, height: 1.45),
          ).paddingOnly(top: AppSpacing.sm).paddingHorizontal(AppSpacing.lg + AppSpacing.xs),
        ],
      ).paddingAll(AppSpacing.xl + AppSpacing.xs),
    );
  }
}
