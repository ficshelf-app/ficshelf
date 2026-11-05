import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/features/library/data/library_query.dart';
import 'package:ficshelf/features/library/use_library_controller.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryFilterBar extends StatelessWidget implements PreferredSizeWidget {
  const new({required this.query, required this.controller, super.key});
  final LibraryQuery query;
  final LibraryControllerState controller;

  @override
  Size get preferredSize => const .fromHeight(44);

  @override
  Widget build(BuildContext context) {
    final shelfId = query.shelf;
    return Container(
      padding: const .only(left: AppSpacing.sm, right: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            spacing: AppSpacing.sm,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: AnimateList(
              interval: 50.ms,
              effects: [
                const FadeEffect(),
                const SlideEffect(begin: Offset(0.2, 0), curve: Curves.easeOut),
              ],
              children: [
                M3EChip(
                  key: const Key('library-shelves'),
                  type: M3EChipType.filter,
                  elevated: true,
                  selected: shelfId != null,
                  label: controller.activeShelf?.name ?? 'Shelves',
                  leading: shelfId != null
                      ? Icon(
                          ShelfIcons.getIcon(controller.activeShelf?.icon),
                          size: AppIconSize.sm,
                          color: ShelfColors.parseColor(controller.activeShelf?.color),
                        )
                      : const Icon(M3EIcons.shelves, size: AppIconSize.sm),
                  onPressed: controller.onOpenShelfFilter,
                ).animate(target: shelfId != null ? 1 : 0).shake(hz: 3, rotation: 0.01),
                M3EBadge(
                  key: const Key('library-filter'),
                  count: controller.activeFilterState.isActive
                      ? controller.activeFilterState.activeCount
                      : null,
                  child: M3EChip(
                    type: M3EChipType.filter,
                    elevated: true,
                    selected: controller.activeFilterState.isActive,
                    label: 'Filters',
                    leading: Icon(
                      controller.activeFilterState.isActive
                          ? M3EIcons.filter_alt
                          : M3EIcons.filter_alt_outlined,
                      size: AppIconSize.sm,
                    ),
                    onPressed: controller.onOpenFilters,
                  ),
                ),
              ],
            ),
          ).expanded(),
          const SizedBox(width: AppSpacing.sm),
          M3EChip(
            key: const Key('library-sort'),
            elevated: true,
            label: 'Sort',
            leading: const Icon(M3EIcons.sort, size: AppIconSize.sm),
            onPressed: controller.onOpenSortOptions,
          ),
        ],
      ),
    );
  }
}
