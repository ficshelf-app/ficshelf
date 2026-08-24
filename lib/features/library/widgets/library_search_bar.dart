import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibrarySearchBar extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool hasQuery;
  final VoidCallback onClear;
  final ValueChanged<String> onSearchChanged;

  const LibrarySearchBar({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.hasQuery,
    required this.onClear,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return M3ESearchBar(
      controller: searchController,
      focusNode: searchFocusNode,
      hintText: 'Search your library...',
      onTapOutside: (_) => searchFocusNode.unfocus(),
      onChanged: onSearchChanged,
      expandOnFocus: true,
    );
  }
}
