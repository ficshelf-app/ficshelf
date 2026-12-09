import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/navigation/library_query.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/features/library/use_library_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef _Pill = ({
  Key key,
  Widget icon,
  String? label,
  String tooltip,
  VoidCallback onPressed,
  M3EButtonDecoration decoration,
});

class LibraryActionRow extends StatelessWidget implements PreferredSizeWidget {
  const new({required this.query, required this.controller, super.key});
  final LibraryQuery query;
  final LibraryControllerState controller;

  static const int _groupSize = 3;
  static const double _pillGap = AppSpacing.xxs;
  static const double _clearGap = AppSpacing.sm;
  static const double _fitSlack = 16;
  static const double _pillChromeWidth = 58;
  static const double _iconPillWidth = 52;
  static const double _countPillWidth = 66;

  @override
  Size get preferredSize => const .fromHeight(48);

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final shelf = controller.activeShelf;
    final filters = controller.activeFilterState;
    final filterCount = filters.isActive ? filters.activeCount : null;
    final resting = M3EButtonDecoration(
      backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHighest),
    );
    M3EButtonDecoration tinted(Color color) => M3EButtonDecoration(
      backgroundColor: WidgetStatePropertyAll(color.alphaPercent(20)),
      foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
    );

    return Padding(
      padding: const .fromLTRB(AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gaps = _pillGap * (_groupSize - 1) + (query.isDefault ? 0 : _clearGap);
          final clearWidth = query.isDefault ? 0.0 : _iconPillWidth;
          final filtersLabel = filterCount == null ? 'Filters' : 'Filters · $filterCount';
          final labelledOthers =
              _labelledPillWidth(context, filtersLabel) +
              _labelledPillWidth(context, 'Sort') +
              clearWidth +
              gaps;
          final needed = _labelledPillWidth(context, shelf?.name ?? 'Shelves') + labelledOthers;
          final compact = needed + _fitSlack > constraints.maxWidth;
          final others = compact
              ? (filterCount == null ? _iconPillWidth : _countPillWidth) +
                    _iconPillWidth +
                    clearWidth +
                    gaps
              : labelledOthers;
          final shelfMaxWidth = (constraints.maxWidth - others).clamp(0.0, double.infinity);
          final shelfNeedsCap =
              _labelledPillWidth(context, shelf?.name ?? 'Shelves') > shelfMaxWidth;

          final pills = <_Pill>[
            (
              key: const Key('library-shelves'),
              icon: shelf == null
                  ? const Icon(M3EIcons.shelves)
                  : ShelfIcon(icon: shelf.icon, color: shelf.color),
              label: shelf?.name ?? 'Shelves',
              tooltip: 'Shelves',
              onPressed: controller.onOpenShelfFilter,
              decoration: shelf == null ? resting : tinted(ShelfColors.of(scheme, shelf.color)),
            ),
            (
              key: const Key('library-filter'),
              icon: Icon(filterCount == null ? M3EIcons.filter_alt_outlined : M3EIcons.filter_alt),
              label: compact
                  ? filterCount?.toString()
                  : filterCount == null
                  ? 'Filters'
                  : 'Filters · $filterCount',
              tooltip: 'Filters',
              onPressed: controller.onOpenFilters,
              decoration: filterCount == null ? resting : tinted(scheme.primary),
            ),
            (
              key: const Key('library-sort'),
              icon: const Icon(M3EIcons.sort),
              label: compact ? null : 'Sort',
              tooltip: 'Sort',
              onPressed: controller.onOpenSortOptions,
              decoration: query.sort == null && query.order == null
                  ? resting
                  : tinted(scheme.primary),
            ),
            if (!query.isDefault)
              (
                key: const Key('library-clear'),
                icon: const Icon(M3EIcons.filter_alt_off_outlined),
                label: null,
                tooltip: 'Clear filters',
                onPressed: controller.onResetFilters,
                decoration: resting,
              ),
          ];

          return Row(
            mainAxisAlignment: .center,
            spacing: _pillGap,
            children: [
              for (final (i, pill) in pills.indexed)
                Padding(
                  padding: .only(left: i == _groupSize ? _clearGap - _pillGap : 0),
                  child: ConstrainedBox(
                    constraints: .loose(
                      Size(i == 0 && shelfNeedsCap ? shelfMaxWidth : double.infinity, 48),
                    ),
                    child: M3EButton(
                      key: pill.key,
                      style: .tonal,
                      decoration: pill.decoration,
                      tooltip: pill.tooltip,
                      semanticLabel: pill.tooltip,
                      icon: pill.icon,
                      label: pill.label == null
                          ? null
                          : Text(pill.label!, maxLines: 1, overflow: .ellipsis),
                      isSelected: i < _groupSize ? false : null,
                      isGroupConnected: i < _groupSize,
                      isFirstInGroup: i == 0,
                      isLastInGroup: i == _groupSize - 1,
                      onPressed: pill.onPressed,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static double _labelledPillWidth(BuildContext context, String text) =>
      _labelWidth(context, text) + _pillChromeWidth;

  static double _labelWidth(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: Theme.of(context).textTheme.labelMedium),
      textDirection: .ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}
