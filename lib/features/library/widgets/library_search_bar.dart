import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibrarySearchBar extends StatelessWidget {
  const new({
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    super.key,
  });
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return M3ESearchBar(
      controller: searchController,
      focusNode: searchFocusNode,
      leading: const Icon(M3EIcons.search_rounded),
      hintText: 'Search your library...',
      margin: AppSpacing.sm,
      focusedMargin: AppSpacing.xs,
      onTapOutside: (_) => searchFocusNode.unfocus(),
      onChanged: onSearchChanged,
    );
  }
}
