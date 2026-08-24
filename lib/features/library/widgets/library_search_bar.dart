import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_input_wrapper.dart';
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
    return CustomInputWrapper(
      focusNode: searchFocusNode,
      child: TextField(
        controller: searchController,
        focusNode: searchFocusNode,
        style: context.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Search your library...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: hasQuery
              ? IconButton(icon: const Icon(Icons.clear, size: 20), onPressed: onClear)
              : null,
          isDense: true,
          fillColor: context.surfaceContainerLow,
          enabledBorder: OutlineInputBorder(borderRadius: .circular(12), borderSide: .none),
        ),
        onTapOutside: (_) => searchFocusNode.unfocus(),
        onChanged: onSearchChanged,
      ),
    );
  }
}
