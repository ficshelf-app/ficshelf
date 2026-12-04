import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/date_formats.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_detail_sheet.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

final _countFormat = NumberFormat.compact();

class MilestoneSections extends StatelessWidget {
  const new({required this.unlocks, required this.stats, super.key});
  final Map<String, MilestoneUnlock> unlocks;
  final MilestoneStats? stats;

  @override
  Widget build(BuildContext context) {
    final unlocked = _stableSorted(
      kAllMilestones.where((m) => unlocks.containsKey(m.id)),
      (a, b) => unlocks[b.id]!.unlockedAt.compareTo(unlocks[a.id]!.unlockedAt),
    );
    final locked = kAllMilestones.where((m) => !unlocks.containsKey(m.id)).toList();
    final fresh = unlocked.where((m) => unlocks[m.id]!.seenAt == null).toList();
    final earlier = unlocked.where((m) => unlocks[m.id]!.seenAt != null).toList();
    final next = _stableSorted(
      locked.where((m) => !m.isHidden),
      (a, b) => stats == null ? 0 : b.progress(stats!).compareTo(a.progress(stats!)),
    );
    final secretCount = locked.length - next.length;

    void openDetail(Milestone m) =>
        showMilestoneDetailSheet(context, milestone: m, unlock: unlocks[m.id], stats: stats);

    _Row unlockedRow(Milestone m) => _Row(
      m.title,
      m.description,
      m.icon,
      trailingText: formatDay(unlocks[m.id]!.unlockedAt),
      onTap: () => openDetail(m),
    );

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.md,
      children: [
        if (fresh.isNotEmpty)
          _MilestoneSection(
            title: 'New',
            tone: _MilestoneTone.fresh,
            rows: [for (final m in fresh) unlockedRow(m)],
          ),
        if (earlier.isNotEmpty)
          _MilestoneSection(
            title: 'Unlocked',
            tone: _MilestoneTone.earned,
            rows: [for (final m in earlier) unlockedRow(m)],
          ),
        if (next.isNotEmpty || secretCount > 0)
          _MilestoneSection(
            title: 'Still to find',
            tone: _MilestoneTone.locked,
            rows: [
              for (final m in next)
                _Row(
                  m.title,
                  m.description,
                  M3EIcons.lock_outline_rounded,
                  trailing: stats == null || m.metric == null
                      ? null
                      : _MilestoneProgress(milestone: m, stats: stats!),
                  onTap: () => openDetail(m),
                ),
            ],
            footerRows: secretCount > 0
                ? [
                    _Row(
                      secretCount == 1 ? '1 secret milestone' : '$secretCount secret milestones',
                      'Hidden until you earn them',
                      M3EIcons.question_mark_rounded,
                    ),
                  ]
                : const [],
          ),
      ],
    );
  }
}

List<Milestone> _stableSorted(
  Iterable<Milestone> items,
  int Function(Milestone a, Milestone b) compare,
) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final order = compare(a.$2, b.$2);
      return order != 0 ? order : a.$1.compareTo(b.$1);
    });
  return [for (final (_, milestone) in indexed) milestone];
}

enum _MilestoneTone { fresh, earned, locked }

class _Row {
  const new(
    this.title,
    this.description,
    this.icon, {
    this.trailingText,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String description;
  final IconData icon;
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
}

class _MilestoneProgress extends StatelessWidget {
  const new({required this.milestone, required this.stats});
  final Milestone milestone;
  final MilestoneStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final value = _countFormat.format(stats[milestone.metric!].clamp(0, milestone.target));
    final target = _countFormat.format(milestone.target);

    return Column(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        M3EProgressIndicator.circular(
          value: milestone.progress(stats),
          size: AppIconSize.xl,
          strokeWidth: 6,
          trackStrokeWidth: 6,
          color: scheme.primary,
          trackColor: scheme.onSurface.alphaPercent(15),
          semanticsLabel: '${milestone.title} progress',
          semanticsValue: '$value of $target',
        ),
        Text(
          '$value / $target',
          style: theme.typeScale.labelSmall.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _MilestoneSection extends StatelessWidget {
  const new({
    required this.title,
    required this.tone,
    required this.rows,
    this.footerRows = const [],
  });
  final String title;
  final _MilestoneTone tone;
  final List<_Row> rows;
  final List<_Row> footerRows;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    final (listColor, badgeColor, badgeIconColor, badgeShape) = switch (tone) {
      _MilestoneTone.fresh => (
        scheme.primaryContainer,
        scheme.primary,
        scheme.onPrimary,
        M3EShapeKind.sunny,
      ),
      _MilestoneTone.earned => (
        scheme.surfaceContainerLow,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        M3EShapeKind.cookie6Sided,
      ),
      _MilestoneTone.locked => (
        scheme.surfaceContainerLow,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        M3EShapeKind.circle,
      ),
    };

    Widget buildList(List<_Row> items, {required bool interactive}) => M3EList(
      itemCount: items.length,
      color: listColor,
      margin: const .symmetric(horizontal: AppSpacing.sm),
      padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      onTap: interactive
          ? (index) {
              AppHaptics.select();
              items[index].onTap?.call();
            }
          : null,
      itemBuilder: (context, index) {
        final row = items[index];
        return M3EListItem(
          headline: row.title,
          supportingText: row.description,
          trailingText: row.trailingText,
          trailing: row.trailing,
          leading: M3EShapeContainer(
            kind: badgeShape,
            width: 48,
            height: 48,
            color: badgeColor,
            child: Icon(row.icon, size: AppIconSize.lg, color: badgeIconColor),
          ),
        );
      },
    );

    return AppSection(
      header: AppSectionHeader(title: title),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.xs,
        children: [
          if (rows.isNotEmpty) buildList(rows, interactive: true),
          if (footerRows.isNotEmpty) buildList(footerRows, interactive: false),
        ],
      ),
    );
  }
}
