import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsSliverHero extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback manageShelves;
  final Future<void> Function(String url)? onOpenSource;

  const DetailsSliverHero({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.manageShelves,
    this.onOpenSource,
  });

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
      ),
    );
  }
}

class _DetailsHeroDelegate extends SliverPersistentHeaderDelegate {
  @override
  final double minExtent;
  @override
  final double maxExtent;

  final bool isLoading;
  final Fic? fic;
  final List<Shelf> shelves;
  final VoidCallback manageShelves;
  final Future<void> Function(String url)? onOpenSource;

  _DetailsHeroDelegate({
    required this.minExtent,
    required this.maxExtent,
    required this.isLoading,
    required this.fic,
    required this.shelves,
    required this.manageShelves,
    this.onOpenSource,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;

    final range = maxExtent - minExtent;
    final progress = range <= 0 ? 0.0 : (1.0 - (shrinkOffset / range).clamp(0.0, 1.0));
    final isScrolledUnder = shrinkOffset > 10;

    final backgroundColor = isScrolledUnder ? scheme.surfaceContainer : scheme.surface;

    return Material(
      color: backgroundColor,
      elevation: isScrolledUnder ? M3EElevation.level1 : 0,
      shadowColor: scheme.shadow,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (progress > 0.05)
              Positioned.fill(
                child: Opacity(
                  opacity: progress,
                  child: Container(
                    decoration: BoxDecoration(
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
              Positioned(
                top: topPadding + kToolbarHeight - (shrinkOffset * 0.4),
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                height: 226.0,
                child: Opacity(
                  opacity: (progress - 0.25).clamp(0.0, 1.0) / 0.75,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (isLoading)
                        const CustomShimmer(width: 144, height: 216, radius: 16)
                      else if (fic != null)
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: scheme.shadow.alphaPercent(20),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: FicCover(fic: fic!, width: 144, height: 216),
                        ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isLoading) ...[
                              const CustomShimmer(height: 24, width: 160, radius: 6),
                              const SizedBox(height: 8),
                              const CustomShimmer(height: 16, width: 100, radius: 6),
                              const SizedBox(height: 12),
                              const CustomShimmer(height: 28, width: 120, radius: 14),
                            ] else if (fic != null) ...[
                              Text(
                                fic!.title,
                                style: theme.typeScale.headlineSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              M3ETappable(
                                onTap: () {
                                  context.router.navigate(LibraryRoute(q: fic!.author));
                                },
                                builder: (context, state) {
                                  final color = state.hovered || state.pressed
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant;
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          fic!.author,
                                          style: theme.typeScale.bodyMedium.copyWith(
                                            color: color,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Icon(M3EIcons.chevron_right_rounded, size: 18, color: color),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _buildShelvesSummary(context, scheme, theme),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Positioned(
              top: topPadding,
              left: 0,
              right: 0,
              height: kToolbarHeight,
              child: Row(
                children: [
                  const SizedBox(width: AppSpacing.xs),
                  M3EIconButton(
                    icon: const Icon(M3EIcons.arrow_back_rounded),
                    tooltip: 'Back',
                    onPressed: () => context.router.maybePop(),
                    variant: .standard,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Opacity(
                      opacity: (1.0 - (progress / 0.35)).clamp(0.0, 1.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fic?.title ?? '',
                            style: theme.typeScale.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (fic?.author.isNotEmpty == true)
                            Text(
                              fic!.author,
                              style: theme.typeScale.labelSmall.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (fic?.source != null && onOpenSource != null)
                    M3EIconButton(
                      icon: const Icon(M3EIcons.open_in_browser_rounded),
                      tooltip: 'Open in Browser',
                      onPressed: () => onOpenSource!(fic!.source!),
                      variant: .standard,
                    ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShelvesSummary(BuildContext context, M3EColorScheme scheme, M3EThemeData theme) {
    if (shelves.isEmpty) {
      return M3EChip(
        type: .assist,
        leading: const Icon(M3EIcons.add_rounded, size: 16),
        label: 'Add to shelf',
        elevated: true,
        onPressed: manageShelves,
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final shelf in shelves) ...[
            M3EChip(
              type: .assist,
              leading: Icon(
                ShelfIcons.getIcon(shelf.icon),
                size: 14,
                color: ShelfColors.parseColor(shelf.color) ?? scheme.secondary,
              ),
              label: shelf.name,
              elevated: true,
              onPressed: manageShelves,
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _DetailsHeroDelegate oldDelegate) {
    return oldDelegate.fic != fic ||
        oldDelegate.isLoading != isLoading ||
        oldDelegate.shelves != shelves;
  }
}
