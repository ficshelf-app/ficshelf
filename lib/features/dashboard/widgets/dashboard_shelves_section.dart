import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardShelvesSection extends StatelessWidget {
  const new(this.shelves, {super.key});
  static final _compact = NumberFormat.compact();

  final List<ShelfWithStats> shelves;

  @override
  Widget build(BuildContext context) {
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
