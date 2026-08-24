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
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return TextField(
      controller: searchController,
      focusNode: searchFocusNode,
      style: theme.typeScale.bodyMedium.copyWith(color: scheme.onSurface),
      decoration: InputDecoration(
        hintText: 'Search your library...',
        prefixIcon: const Icon(M3EIcons.search),
        suffixIcon: hasQuery
            ? IconButton(icon: const Icon(M3EIcons.clear, size: 20), onPressed: onClear)
            : null,
        isDense: true,
      ),
      onTapOutside: (_) => searchFocusNode.unfocus(),
      onChanged: onSearchChanged,
    );
  }
}
