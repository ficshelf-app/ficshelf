import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/features/dashboard/use_discovery.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Reading + Shelves / Statistics + Milestones / dual Discovery columns.
class DashboardColumns extends StatelessWidget {
  const new({
    required this.banners,
    required this.reading,
    required this.stats,
    this.onViewAllReading,
    super.key,
  });

  final List<Widget> banners;
  final List<Fic> reading;
  final Widget stats;
  final VoidCallback? onViewAllReading;

  @override
  Widget build(BuildContext context) {
    final readingColumn = reading.isEmpty
        ? null
        : AppSection(
            header: AppSectionHeader(
              title: 'Currently reading',
              action: reading.length <= 5 || onViewAllReading == null
                  ? null
                  : M3EChip(
                      type: .filter,
                      elevated: true,
                      label: 'View all',
                      onPressed: onViewAllReading,
                    ),
            ),
            child: Column(
              spacing: AppSpacing.xs,
              children: [
                for (final fic in reading.take(5))
                  QuickUpdateSection(key: ValueKey(fic.id), fic: fic),
              ],
            ).paddingSymmetric(horizontal: AppSpacing.xs),
          );
    const shelvesSection = _DashboardShelvesSection();
    const milestonesCard = _DashboardMilestonesCard();
    const discoveryColumns = _DashboardDiscoveryColumns();
    Widget scroll(List<Widget> children) => SingleChildScrollView(
      padding: .only(bottom: AppChrome.shellScrollClearance(context)),
      child: Column(crossAxisAlignment: .stretch, spacing: AppSpacing.md, children: children),
    );

    return Align(
      alignment: .topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1440),
        child: Padding(
          padding: const .symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              ...banners,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final threeCols = readingColumn != null && constraints.maxWidth >= 1140;
                    return Row(
                      crossAxisAlignment: .start,
                      spacing: AppSpacing.sm,
                      children: [
                        if (readingColumn != null)
                          Expanded(
                            child: scroll([
                              readingColumn,
                              if (!threeCols) stats,
                              if (!threeCols) milestonesCard,
                              shelvesSection,
                            ]),
                          )
                        else
                          Expanded(child: scroll([stats, milestonesCard, shelvesSection])),
                        if (threeCols) Expanded(child: scroll([stats, milestonesCard])),
                        Expanded(child: scroll([discoveryColumns])),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardDiscoveryColumns extends HookWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final discovery = useDiscovery();
    if (discovery.error != null) {
      return AppSection(
        header: const AppSectionHeader(title: 'Discovery'),
        child: AppStateView.error(
          title: "Couldn't load these fics",
          message: userMessage(discovery.error),
          onRetry: discovery.onRetry,
          compact: true,
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.md,
      children: [
        AppSection(
          header: const AppSectionHeader(title: 'Just added'),
          child: DiscoveryList(
            fics: discovery.latest,
            isLoading: discovery.isLoading,
            onSeeAll: () => context.router.navigate(LibraryRoute(status: ReadStatus.unread.value)),
          ),
        ),
        AppSection(
          header: const AppSectionHeader(title: 'Recently finished'),
          child: DiscoveryList(
            fics: discovery.finished,
            isLoading: discovery.isLoading,
            onSeeAll: () =>
                context.router.navigate(LibraryRoute(status: ReadStatus.finished.value)),
          ),
        ),
      ],
    );
  }
}

class _DashboardShelvesSection extends HookWidget {
  const new();
  static final _compact = NumberFormat.compact();

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<ShelvesDao>()) return const SizedBox.shrink();
    final shelvesDao = getIt<ShelvesDao>();
    final snapshot = useStream(useMemoized(() => shelvesDao.queryShelfStats().watch()));
    final shelves = snapshot.data ?? const <ShelfWithStats>[];
    if (shelves.isEmpty) return const SizedBox.shrink();

    final visible = shelves.take(4).toList(growable: false);
    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: AppSectionHeader(
        title: 'Shelves',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: 'View all',
          onPressed: () => context.router.navigate(const ShelvesRoute()),
        ),
      ),
      child: M3EList(
        itemCount: visible.length,
        color: scheme.surfaceContainerLow,
        innerRadius: AppRadius.cornerJoin,
        margin: const .symmetric(horizontal: AppSpacing.sm),
        padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        onTap: (index) => context.router.navigate(LibraryRoute(shelf: visible[index].shelf.id)),
        itemBuilder: (context, index) {
          final item = visible[index];
          final ficLabel = item.ficCount == 1 ? '1 fic' : '${_compact.format(item.ficCount)} fics';
          final wordsLabel = '${_compact.format(item.totalWords)} words';
          final readingLabel = item.readingCount > 0 ? ' · ${item.readingCount} reading' : '';
          return M3EListItem(
            leading: ShelfIconTile(icon: item.shelf.icon, color: item.shelf.color),
            headline: item.shelf.name,
            supportingText: '$ficLabel · $wordsLabel$readingLabel',
            trailing: Icon(
              M3EIcons.chevron_right,
              size: AppIconSize.md,
              color: scheme.onSurfaceVariant.alphaPercent(60),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardMilestonesCard extends HookWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<MilestonesDao>()) return const SizedBox.shrink();
    final milestonesDao = getIt<MilestonesDao>();
    final snapshot = useStream(useMemoized(() => milestonesDao.queryUnlocks().watch()));
    if (!snapshot.hasData) return const SizedBox.shrink();

    final unlocks = snapshot.data!;
    final unlocked = unlocks.length;
    final total = kAllMilestones.length;
    final unseen = unlocks.where((u) => u.seenAt == null).length;
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return AppSection(
      header: AppSectionHeader(
        title: 'Milestones',
        action: M3EChip(
          type: .filter,
          elevated: true,
          label: 'View all',
          onPressed: () => context.router.navigate(const MilestonesRoute()),
        ),
      ),
      child: M3ECard(
        variant: .filled,
        color: scheme.surfaceContainerLow,
        borderRadius: .circular(AppRadius.lg),
        padding: const .all(AppSpacing.md),
        onPressed: () => context.router.navigate(const MilestonesRoute()),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(M3EIcons.emoji_events, color: scheme.warning, size: AppIconSize.lg),
                Expanded(
                  child: Row(
                    crossAxisAlignment: .baseline,
                    textBaseline: .alphabetic,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        '$unlocked',
                        style: typeScale.headlineSmall.copyWith(
                          fontWeight: .w700,
                          height: 1,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        'of $total unlocked',
                        style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (unseen > 0)
                  Text(
                    '$unseen new',
                    style: typeScale.labelMedium.copyWith(color: scheme.warning, fontWeight: .w700),
                  ),
                Icon(
                  M3EIcons.chevron_right,
                  size: AppIconSize.md,
                  color: scheme.onSurfaceVariant.alphaPercent(60),
                ),
              ],
            ),
            M3EProgressIndicator.linear(
              value: total == 0 ? 0 : unlocked / total,
              color: scheme.warning,
              trackColor: scheme.onSurface.alphaPercent(12),
              semanticsLabel: 'Milestones unlocked',
            ),
          ],
        ),
      ).paddingSymmetric(horizontal: AppSpacing.sm),
    );
  }
}
