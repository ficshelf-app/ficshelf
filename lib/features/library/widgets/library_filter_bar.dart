import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/library/data/library_query.dart';
import 'package:ficshelf/features/library/use_library_controller.dart';
import 'package:ficshelf/features/library/widgets/library_search_bar.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryFilterBar extends StatelessWidget implements PreferredSizeWidget {
  final LibraryQuery query;
  final LibraryControllerState controller;

  const LibraryFilterBar({super.key, required this.query, required this.controller});

  @override
  Size get preferredSize => const .fromHeight(98);

  @override
  Widget build(BuildContext context) {
    final shelfId = query.shelf;
    return Container(
      padding: const .only(left: AppSpacing.sm, right: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          LibrarySearchBar(
            searchController: controller.searchController,
            searchFocusNode: controller.searchFocusNode,
            hasQuery: query.q != null && query.q!.isNotEmpty,
            onClear: controller.onClearSearch,
            onSearchChanged: controller.onSearchQueryChanged,
          ),
          Row(
            children: [
              Row(
                spacing: AppSpacing.xs + AppSpacing.xxs,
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
                      selected: shelfId != null,
                      label: controller.activeShelfName,
                      leading: shelfId != null
                          ? Icon(
                              ShelfIcons.getIcon(controller.activeShelfIcon),
                              size: 14,
                              color: controller.activeShelfColor,
                            )
                          : const Icon(M3EIcons.shelves, size: 14),
                      onPressed: controller.onOpenShelfFilter,
                    ).animate(target: shelfId != null ? 1 : 0).shake(hz: 3, rotation: 0.01),
                    M3EBadge(
                      key: const Key('library-filter'),
                      count: controller.activeFilterState.isActive
                          ? controller.activeFilterState.activeCount
                          : null,
                      child: M3EChip(
                        type: M3EChipType.filter,
                        selected: controller.activeFilterState.isActive,
                        label: 'Filters',
                        leading: Icon(
                          controller.activeFilterState.isActive
                              ? M3EIcons.filter_alt
                              : M3EIcons.filter_alt_outlined,
                          size: 14,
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
                type: M3EChipType.assist,
                label: 'Sort',
                leading: const Icon(M3EIcons.sort, size: 14),
                onPressed: controller.onOpenSortOptions,
              ),
              if (!query.isDefault) ...[
                const SizedBox(width: AppSpacing.xs),
                M3EChip(
                  type: M3EChipType.assist,
                  label: '',
                  leading: const Icon(M3EIcons.filter_alt_off_outlined, size: 14),
                  onPressed: controller.onResetFilters,
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn(),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
