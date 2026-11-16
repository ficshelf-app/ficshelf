import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MilestoneSections extends StatelessWidget {
  const new({required this.stats, required this.seenIds, super.key});
  final MilestoneStats? stats;
  final Set<String> seenIds;

  @override
  Widget build(BuildContext context) {
    final stats = this.stats;
    final unlocked = [
      for (final m in kAllMilestones)
        if (stats != null && m.isUnlocked(stats)) m,
    ];
    final locked = kAllMilestones.where((m) => !unlocked.contains(m)).toList();
    final fresh = unlocked.where((m) => !seenIds.contains(m.id)).toList();
    final earlier = unlocked.where((m) => seenIds.contains(m.id)).toList();
    final next = locked.where((m) => !m.isHidden).toList();
    final secretCount = locked.length - next.length;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.md,
      children: [
        if (fresh.isNotEmpty)
          _MilestoneSection(
            title: 'New',
            tone: _MilestoneTone.fresh,
            rows: [for (final m in fresh) (m.title, m.description, m.icon)],
          ),
        if (earlier.isNotEmpty)
          _MilestoneSection(
            title: 'Unlocked',
            tone: _MilestoneTone.earned,
            rows: [for (final m in earlier) (m.title, m.description, m.icon)],
          ),
        if (next.isNotEmpty || secretCount > 0)
          _MilestoneSection(
            title: 'Still to find',
            tone: _MilestoneTone.locked,
            rows: [
              for (final m in next) (m.title, m.description, M3EIcons.lock_outline_rounded),
              if (secretCount > 0)
                (
                  secretCount == 1 ? '1 secret milestone' : '$secretCount secret milestones',
                  'Hidden until you earn them',
                  M3EIcons.question_mark_rounded,
                ),
            ],
          ),
      ],
    );
  }
}

enum _MilestoneTone { fresh, earned, locked }

typedef _Row = (String title, String description, IconData icon);

class _MilestoneSection extends StatelessWidget {
  const new({required this.title, required this.tone, required this.rows});
  final String title;
  final _MilestoneTone tone;
  final List<_Row> rows;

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

    return AppSection(
      header: AppSectionHeader(title: title),
      child: M3EList(
        itemCount: rows.length,
        color: listColor,
        margin: const .symmetric(horizontal: AppSpacing.sm),
        padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
        itemBuilder: (context, index) {
          final (title, description, icon) = rows[index];
          return M3EListItem(
            headline: title,
            supportingText: description,
            leading: M3EShapeContainer(
              kind: badgeShape,
              width: 48,
              height: 48,
              color: badgeColor,
              child: Icon(icon, size: AppIconSize.lg, color: badgeIconColor),
            ),
          );
        },
      ),
    );
  }
}
