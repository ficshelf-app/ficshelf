import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/library/data/library_query.dart';
import 'package:ficshelf/features/library/use_library_controller.dart';
import 'package:ficshelf/features/library/widgets/library_filter_bar.dart';
import 'package:ficshelf/features/library/widgets/library_paged_list.dart';
import 'package:ficshelf/features/library/widgets/library_scroll_to_top_fab.dart';
import 'package:ficshelf/features/library/widgets/library_search_bar.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class LibraryScreen extends HookWidget {
  const new({
    super.key,
    @QueryParam('q') this.q,
    @QueryParam('status') this.status,
    @QueryParam('ficStatus') this.ficStatus,
    @QueryParam('sort') this.sort,
    @QueryParam('order') this.order,
    @QueryParam('preset') this.preset,
    @QueryParam('start') this.start,
    @QueryParam('end') this.end,
    @QueryParam('rating') this.rating,
    @QueryParam('shelf') this.shelf,
    @QueryParam('wMin') this.wordsMin,
    @QueryParam('wMax') this.wordsMax,
  });
  final String? q;
  final String? status;
  final String? ficStatus;
  final String? sort;
  final String? order;
  final String? preset;
  final DateTime? start;
  final DateTime? end;
  final int? rating;
  final String? shelf;
  final int? wordsMin;
  final int? wordsMax;

  @override
  Widget build(BuildContext context) {
    final query = LibraryQuery(
      q: q,
      status: status,
      ficStatus: ficStatus,
      sort: sort,
      order: order,
      preset: preset,
      start: start,
      end: end,
      rating: rating,
      shelf: shelf,
      wordsMin: wordsMin,
      wordsMax: wordsMax,
    );
    final controller = useLibraryController(query: query);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (controller.searchFocusNode.hasFocus) {
          controller.searchFocusNode.unfocus();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          // design-ok: M3EAppBar.top has no bottom slot for the filter bar
          automaticallyImplyLeading: false,
          leading: const ShellDrawerButton(),
          surfaceTintColor: Colors.transparent,
          title: LibrarySearchBar(
            searchController: controller.searchController,
            searchFocusNode: controller.searchFocusNode,
            hasQuery: query.q != null && query.q!.isNotEmpty,
            onClear: controller.onClearSearch,
            onSearchChanged: controller.onSearchQueryChanged,
          ),
          titleSpacing: 0,
          actions: [
            Visibility(
              visible: !query.isDefault,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: M3EIconButton(
                tooltip: 'Clear filters',
                icon: const Icon(M3EIcons.filter_alt_off_outlined),
                onPressed: controller.onResetFilters,
                variant: .standard,
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const .fromHeight(48),
            child: LibraryFilterBar(query: query, controller: controller),
          ),
        ),
        body: M3ERefreshIndicator.contained(
          onRefresh: controller.onRefresh,
          child: CustomScrollView(
            controller: controller.scrollController,
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              LibraryPagedList(
                pagingController: controller.pagingController,
                shouldAnimateItems: controller.shouldAnimateItems,
                isDefault: query.isDefault,
                onClearFilters: controller.onResetFilters,
              ),
            ],
          ),
        ),
        floatingActionButton: LibraryScrollToTopFab(
          visible: controller.showScrollToTop,
          onPressed: controller.onScrollToTop,
        ),
        floatingActionButtonLocation: .endFloat,
      ),
    );
  }
}
