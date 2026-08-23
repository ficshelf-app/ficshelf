import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/fics/library/data/library_query.dart';
import 'package:ficshelf/features/fics/library/use_library_controller.dart';
import 'package:ficshelf/features/fics/library/widgets/library_search_bar.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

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
                    ActionChip(
                      key: const Key("library-shelves"),
                      materialTapTargetSize: .shrinkWrap,
                      visualDensity: .compact,
                      backgroundColor: shelfId != null
                          ? controller.activeShelfColor?.alphaPercent(15)
                          : null,
                      side: shelfId != null
                          ? BorderSide(
                              color:
                                  controller.activeShelfColor?.alphaPercent(50) ??
                                  Colors.transparent,
                              width: 1,
                            )
                          : null,
                      avatar: shelfId != null
                          ? Icon(
                              ShelfIcons.getIcon(controller.activeShelfIcon),
                              size: 14,
                              color: controller.activeShelfColor,
                            )
                          : const Icon(Icons.shelves, size: 14),
                      label: Text(
                        controller.activeShelfName,
                        style: TextStyle(
                          fontSize: AppTypeScale.compact,
                          color: shelfId != null ? controller.activeShelfColor : null,
                        ),
                        overflow: .visible,
                      ),
                      onPressed: controller.onOpenShelfFilter,
                    ).animate(target: shelfId != null ? 1 : 0).shake(hz: 3, rotation: 0.01),
                    Badge(
                      key: const Key("library-filter"),
                      isLabelVisible: controller.activeFilterState.isActive,
                      label: Text(controller.activeFilterState.activeCount.toString()),
                      child: ActionChip(
                        materialTapTargetSize: .shrinkWrap,
                        visualDensity: .compact,
                        avatar: Icon(
                          controller.activeFilterState.isActive
                              ? Icons.filter_alt
                              : Icons.filter_alt_outlined,
                          size: 14,
                          color: controller.activeFilterState.isActive ? context.primary : null,
                        ),
                        label: Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: AppTypeScale.compact,
                            color: controller.activeFilterState.isActive ? context.primary : null,
                            fontWeight: controller.activeFilterState.isActive
                                ? FontWeight.w600
                                : null,
                            overflow: .visible,
                          ),
                        ),
                        onPressed: controller.onOpenFilters,
                      ),
                    ),
                  ],
                ),
              ).expanded(),
              const SizedBox(width: AppSpacing.sm),
              ActionChip(
                key: const Key("library-sort"),
                materialTapTargetSize: .shrinkWrap,
                visualDensity: .compact,
                avatar: const Icon(Icons.sort, size: 14),
                label: const Text(
                  'Sort',
                  style: TextStyle(fontSize: AppTypeScale.compact, overflow: .visible),
                ),
                onPressed: controller.onOpenSortOptions,
              ),
              if (!query.isDefault) ...[
                const SizedBox(width: AppSpacing.xs),
                ActionChip(
                  materialTapTargetSize: .shrinkWrap,
                  visualDensity: .compact,
                  avatar: const Icon(Icons.filter_alt_off_outlined, size: 14),
                  label: const SizedBox.shrink(),
                  padding: EdgeInsets.zero,
                  labelPadding: EdgeInsets.zero,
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
