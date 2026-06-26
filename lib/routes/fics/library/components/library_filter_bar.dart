import 'dart:async';
import 'package:flutter/material.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/utils/design_tokens.dart';

import 'package:flutter_hooks/flutter_hooks.dart';

class LibraryFilterBar extends HookWidget implements PreferredSizeWidget {
  final String? q;
  final String? status;
  final String? sort;
  final String? order;
  final String? preset;
  final DateTime? start;
  final DateTime? end;
  final int? rating;
  final String? shelf;
  final int? wordsMin;
  final int? wordsMax;

  final FocusNode searchFocusNode;
  final TextEditingController searchController;

  final Color? activeShelfColor;
  final String? activeShelfIcon;
  final String activeShelfName;
  final FilterState activeFilterState;
  final bool isDefault;

  final VoidCallback openShelfFilter;
  final VoidCallback openFilters;
  final VoidCallback openSortOptions;
  final VoidCallback resetAllFilters;

  const LibraryFilterBar({
    super.key,
    this.q,
    this.status,
    this.sort,
    this.order,
    this.preset,
    this.start,
    this.end,
    this.rating,
    this.shelf,
    this.wordsMin,
    this.wordsMax,
    required this.searchFocusNode,
    required this.searchController,
    this.activeShelfColor,
    this.activeShelfIcon,
    required this.activeShelfName,
    required this.activeFilterState,
    required this.isDefault,
    required this.openShelfFilter,
    required this.openFilters,
    required this.openSortOptions,
    required this.resetAllFilters,
  });

  @override
  Size get preferredSize => const .fromHeight(98);

  @override
  Widget build(BuildContext context) {
    final debounceTimer = useRef<Timer?>(null);

    useEffect(() {
      return () => debounceTimer.value?.cancel();
    }, []);

    return Container(
      padding: const .only(left: AppSpacing.sm, right: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          CustomInputWrapper(
            focusNode: searchFocusNode,
            child: TextField(
              controller: searchController,
              focusNode: searchFocusNode,
              style: context.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Search your library...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: q != null && q!.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          searchController.clear();
                          context.router.navigate(LibraryRoute());
                          searchFocusNode.unfocus();
                        },
                      )
                    : null,
                isDense: true,
                fillColor: context.surfaceContainerLow,
                enabledBorder: OutlineInputBorder(borderRadius: .circular(12), borderSide: .none),
              ),
              onTapOutside: (_) => searchFocusNode.unfocus(),
              onChanged: (value) {
                debounceTimer.value?.cancel();
                debounceTimer.value = Timer(const Duration(milliseconds: 500), () {
                  context.router.navigate(
                    LibraryRoute(
                      q: value,
                      status: status,
                      sort: sort,
                      order: order,
                      preset: preset,
                      start: start,
                      end: end,
                      rating: rating,
                      shelf: shelf,
                      wordsMin: wordsMin,
                      wordsMax: wordsMax,
                    ),
                  );
                });
              },
            ),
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
                      backgroundColor: shelf != null ? activeShelfColor?.alphaPercent(15) : null,
                      side: shelf != null
                          ? BorderSide(
                              color: activeShelfColor?.alphaPercent(50) ?? Colors.transparent,
                              width: 1,
                            )
                          : null,
                      avatar: shelf != null
                          ? Icon(
                              ShelfIcons.getIcon(activeShelfIcon),
                              size: 14,
                              color: activeShelfColor,
                            )
                          : const Icon(Icons.shelves, size: 14),
                      label: Text(
                        activeShelfName,
                        style: TextStyle(
                          fontSize: AppTypeScale.compact,
                          color: shelf != null ? activeShelfColor : null,
                        ),
                        overflow: .visible,
                      ),
                      onPressed: openShelfFilter,
                    ).animate(target: shelf != null ? 1 : 0).shake(hz: 3, rotation: 0.01),
                    Badge(
                      key: const Key("library-filter"),
                      isLabelVisible: activeFilterState.isActive,
                      label: Text(activeFilterState.activeCount.toString()),
                      child: ActionChip(
                        materialTapTargetSize: .shrinkWrap,
                        visualDensity: .compact,
                        avatar: Icon(
                          activeFilterState.isActive ? Icons.filter_alt : Icons.filter_alt_outlined,
                          size: 14,
                          color: activeFilterState.isActive ? context.primary : null,
                        ),
                        label: Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: AppTypeScale.compact,
                            color: activeFilterState.isActive ? context.primary : null,
                            fontWeight: activeFilterState.isActive ? FontWeight.w600 : null,
                            overflow: .visible,
                          ),
                        ),
                        onPressed: openFilters,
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
                onPressed: openSortOptions,
              ),
              if (!isDefault) ...[
                const SizedBox(width: AppSpacing.xs),
                ActionChip(
                  materialTapTargetSize: .shrinkWrap,
                  visualDensity: .compact,
                  avatar: const Icon(Icons.filter_alt_off_outlined, size: 14),
                  label: const SizedBox.shrink(),
                  padding: EdgeInsets.zero,
                  labelPadding: EdgeInsets.zero,
                  onPressed: resetAllFilters,
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn(),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
