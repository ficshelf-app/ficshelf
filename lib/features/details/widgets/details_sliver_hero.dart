import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_back_button.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsSliverHero extends StatelessWidget {
  const new({
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.manageShelves,
    required this.onOpenSource,
    this.update,
    this.onClose,
    super.key,
  });
  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback manageShelves;
  final Future<void> Function(String url) onOpenSource;
  final RefreshUpdate? update;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final minExtent = topPadding + kToolbarHeight;
    final maxExtent = topPadding + 284.0;

    return SliverPersistentHeader(
      pinned: true,
      delegate: _DetailsHeroDelegate(
        minExtent: minExtent,
        maxExtent: maxExtent,
        isLoading: isLoading,
        fic: fic,
        shelves: shelves,
        manageShelves: manageShelves,
        onOpenSource: onOpenSource,
        update: update,
        onClose: onClose,
      ),
    );
  }
}

class _DetailsHeroDelegate extends SliverPersistentHeaderDelegate {
  new({
    required this.minExtent,
    required this.maxExtent,
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.manageShelves,
    required this.onOpenSource,
    required this.update,
    required this.onClose,
  });
  @override
  final double minExtent;
  @override
  final double maxExtent;

  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback manageShelves;
  final Future<void> Function(String url) onOpenSource;
  final RefreshUpdate? update;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final scheme = M3ETheme.of(context).colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;

    final range = maxExtent - minExtent;
    final progress = range <= 0 ? 0.0 : (1.0 - (shrinkOffset / range).clamp(0.0, 1.0));
    final isScrolledUnder = shrinkOffset > 10;
    final embedded = onClose != null;
    final baseColor = embedded ? scheme.surfaceContainerLow : scheme.surface;
    final backgroundColor = isScrolledUnder ? scheme.surfaceContainer : baseColor;

    return Material(
      color: backgroundColor,
      elevation: isScrolledUnder ? M3EElevation.level1 : 0,
      shadowColor: scheme.shadow,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (progress > 0.05 && !embedded)
              Positioned.fill(
                child: Opacity(
                  opacity: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      // design-ok: tonal fade into the collapsed bar, not decoration
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [scheme.surfaceContainerLow, scheme.surface],
                      ),
                    ),
                  ),
                ),
              ),

            if (progress > 0.05)
              _HeroExpanded(
                top: topPadding + kToolbarHeight - (shrinkOffset * 0.4),
                opacity: (progress - 0.25).clamp(0.0, 1.0) / 0.75,
                isLoading: isLoading,
                fic: fic,
                shelves: shelves,
                onManageShelves: manageShelves,
                update: update,
              ),

            _HeroCollapsedBar(
              top: topPadding,
              titleOpacity: (1.0 - (progress / 0.35)).clamp(0.0, 1.0),
              fic: fic,
              onOpenSource: onOpenSource,
              onClose: onClose,
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _DetailsHeroDelegate oldDelegate) {
    return oldDelegate.fic != fic ||
        oldDelegate.isLoading != isLoading ||
        oldDelegate.shelves != shelves ||
        oldDelegate.update != update ||
        oldDelegate.onClose != onClose;
  }
}

class _HeroExpanded extends StatelessWidget {
  const new({
    required this.top,
    required this.opacity,
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.onManageShelves,
    required this.update,
  });
  final double top;
  final double opacity;
  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback onManageShelves;
  final RefreshUpdate? update;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final fic = this.fic;

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      height: 226,
      child: ReadingColumn(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Opacity(
            opacity: opacity,
            child: Row(
              children: [
                if (isLoading)
                  FicCover.placeholder(144)
                else if (fic != null)
                  CoverFlightTarget(
                    ficId: fic.id,
                    child: buildDownloadCoverHero(
                      ficId: fic.id,
                      enabled: opacity > 0.4,
                      child: FicCover(fic: fic, width: 144),
                    ),
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisAlignment: .center,
                    mainAxisSize: .min,
                    children: [
                      if (isLoading) ...[
                        const CustomShimmer(height: 24, width: 160, radius: AppRadius.sm),
                        const SizedBox(height: AppSpacing.sm),
                        const CustomShimmer(height: 16, width: 100, radius: AppRadius.sm),
                        const SizedBox(height: AppSpacing.md),
                        const CustomShimmer(height: 28, width: 120, radius: AppRadius.round),
                      ] else if (fic != null) ...[
                        if (update case final update?) ...[
                          RefreshUpdateBadge(update),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        Text(
                          fic.title,
                          style: theme.typeScale.headlineSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                          maxLines: 3,
                          overflow: .ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        M3ETappable(
                          onTap: () {
                            context.router.navigate(LibraryRoute(q: fic.author));
                          },
                          builder: (context, state) {
                            final color = state.hovered || state.pressed
                                ? scheme.primary
                                : scheme.onSurfaceVariant;
                            return Row(
                              mainAxisSize: .min,
                              children: [
                                Flexible(
                                  child: Text(
                                    fic.author,
                                    style: theme.typeScale.bodyMedium.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: .ellipsis,
                                  ),
                                ),
                                Icon(
                                  M3EIcons.chevron_right_rounded,
                                  size: AppIconSize.md,
                                  color: color,
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _ShelvesSummary(shelves: shelves, onManage: onManageShelves),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCollapsedBar extends StatelessWidget {
  const new({
    required this.top,
    required this.titleOpacity,
    required this.fic,
    required this.onOpenSource,
    this.onClose,
  });
  final double top;
  final double titleOpacity;
  final Fic? fic;
  final Future<void> Function(String url) onOpenSource;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final fic = this.fic;

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      height: kToolbarHeight,
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.xs),
          if (onClose case final close?)
            M3EIconButton(
              icon: const Icon(M3EIcons.close),
              tooltip: 'Close details',
              onPressed: close,
              variant: .standard,
            )
          else
            const AppBackButton(),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Opacity(
              opacity: titleOpacity,
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    fic?.title ?? '',
                    style: theme.typography.emphasized.titleMedium,
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  if (fic != null && fic.author.isNotEmpty)
                    Text(
                      fic.author,
                      style: theme.typeScale.labelSmall.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                ],
              ),
            ),
          ),
          if (fic?.source case final source?)
            M3EIconButton(
              icon: const Icon(M3EIcons.open_in_browser_rounded),
              tooltip: 'Open in browser',
              onPressed: () => onOpenSource(source),
              variant: .standard,
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }
}

class _ShelvesSummary extends StatelessWidget {
  const new({required this.shelves, required this.onManage});
  final List<Shelf> shelves;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    if (shelves.isEmpty) {
      return M3EChip(
        leading: const Icon(M3EIcons.add_rounded, size: AppIconSize.sm),
        label: 'Add to shelf',
        elevated: true,
        onPressed: onManage,
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final shelf in shelves) ...[
            M3EChip(
              leading: ShelfIcon(icon: shelf.icon, color: shelf.color, size: AppIconSize.sm),
              label: shelf.name,
              elevated: true,
              onPressed: onManage,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
