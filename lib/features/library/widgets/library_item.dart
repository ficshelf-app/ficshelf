import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:ficshelf/features/library/widgets/library_quick_triage.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryItem extends HookWidget {
  const new({required this.fic, required this.position, this.update, super.key});
  static final _wordCountFormat = NumberFormat.compact();

  static const double coverWidth = 80;
  static const double padding = AppSpacing.md;
  static const EdgeInsets margin = .symmetric(
    horizontal: AppSpacing.sm,
    vertical: AppSpacing.xxs / 2,
  );

  static BorderRadius radiusFor(M3ECardPosition position) => calculateCardRadius(
    position: position,
    outerRadius: M3EListCardListTheme.defaultOuterRadius,
    innerRadius: AppRadius.cornerJoin,
  );

  final Fic fic;
  final M3ECardPosition position;
  final RefreshUpdate? update;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final coverKey = useMemoized(GlobalKey.new);
    final cardKey = useMemoized(GlobalKey.new);

    void openDetails() {
      FocusScope.of(context).unfocus();
      if (context.mounted) {
        pushDetailsWithCover(context, fic: fic, coverKey: coverKey);
      }
    }

    Future<void> manageShelves(Fic activeFic, List<Shelf> currentShelves) async {
      if (!context.mounted || !getIt.isRegistered<ShelvesDao>()) return;
      final shelvesDao = getIt<ShelvesDao>();
      final selected = await showM3EModalBottomSheet<List<String>>(
        context: context,
        builder: (_) => ShelfSelectionSheet(
          initialSelectedShelfIds: currentShelves.map((s) => s.id).toList(),
          onCreateShelf: ShelfEditSheet.show,
        ),
      );
      if (selected != null) {
        await shelvesDao.setFicShelves(activeFic.id, selected);
      }
    }

    void moveToTrash(Fic activeFic) {
      if (!getIt.isRegistered<FicsDao>()) return;
      final ficsDao = getIt<FicsDao>();
      unawaited(ficsDao.deleteFic(activeFic.id));
      if (!context.mounted) return;
      AppNotifications.showInfo(
        context,
        'Moved "${activeFic.title}" to trash',
        action: AppNotificationAction(
          label: 'Undo',
          onPressed: () => unawaited(ficsDao.restoreFic(activeFic.id)),
        ),
      );
    }

    List<QuickTriageAction> buildTriageActions(Fic activeFic, List<Shelf> shelves) {
      final source = activeFic.source?.trim();
      final canDownload = source != null && source.isNotEmpty;

      return [
        if (getIt.isRegistered<ShelvesDao>())
          QuickTriageAction(
            label: 'Manage shelves',
            icon: M3EIcons.library_books,
            trailingText: shelves.isEmpty ? null : '${shelves.length}',
            onTap: () => unawaited(manageShelves(activeFic, shelves)),
          ),
        if (canDownload)
          QuickTriageAction(
            label: 'Download EPUB',
            icon: M3EIcons.download_rounded,
            onTap: () {
              if (context.mounted) {
                unawaited(context.router.push(DownloadRoute(ficId: activeFic.id, source: source)));
              }
            },
          ),
        QuickTriageAction(
          label: 'Edit',
          icon: M3EIcons.edit_rounded,
          onTap: () {
            if (context.mounted) {
              unawaited(context.router.push(EditRoute(ficId: activeFic.id)));
            }
          },
        ),
        if (getIt.isRegistered<FicsDao>())
          QuickTriageAction(
            label: 'Move to trash',
            icon: M3EIcons.delete_outline_rounded,
            isDestructive: true,
            onTap: () => moveToTrash(activeFic),
          ),
      ];
    }

    final statusTone = switch (fic.readStatus) {
      .reading => scheme.emphasis,
      .finished => scheme.success,
      .abandoned => scheme.danger,
      _ => null,
    };

    return Padding(
      padding: margin,
      child: KeyedSubtree(
        key: cardKey,
        child: M3ECard(
          borderRadius: radiusFor(position),
          padding: EdgeInsets.zero,
          onPressed: openDetails,
          onLongPress: () {
            FocusScope.of(context).unfocus();
            AppHaptics.confirm();
            unawaited(
              showLibraryQuickTriage(
                context,
                fic: fic,
                update: update,
                sourceKey: cardKey,
                onOpenDetails: openDetails,
                actionsBuilder: buildTriageActions,
              ),
            );
          },
          child: Row(
            crossAxisAlignment: .start,
            children: [
              KeyedSubtree(
                key: coverKey,
                child: FicCover(fic: fic),
              ),
              const SizedBox(width: padding),
              SizedBox(
                height: FicCover.heightFor(coverWidth),
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      fic.title,
                      style: theme.typography.emphasized.titleMedium.copyWith(
                        color: scheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: .ellipsis,
                    ),
                    Text(
                      fic.author,
                      style: theme.typeScale.bodySmall.copyWith(
                        color: scheme.onSurface.alphaPercent(75),
                      ),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                    if (fic.description != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        fic.description!,
                        maxLines: 2,
                        style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                        overflow: .ellipsis,
                      ).expanded(),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          M3EIcons.library_books,
                          size: AppIconSize.sm,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '${_wordCountFormat.format(fic.words)} words',
                          style: theme.typeScale.bodySmall.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: AppTypeScale.caption,
                          ),
                          maxLines: 1,
                          overflow: .ellipsis,
                        ).expanded(),
                        if (update case final update?) ...[
                          RefreshUpdateBadge(update),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        StatusPill(
                          label: fic.readStatus.label,
                          color: statusTone ?? scheme.onSurface,
                          background: statusTone == null ? scheme.onSurface.alphaPercent(5) : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ).expanded(),
            ],
          ).paddingAll(padding),
        ),
      ),
    );
  }
}
