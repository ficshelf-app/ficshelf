import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:material_ui/material_ui.dart';

class LibraryErrorIndicator extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const LibraryErrorIndicator({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.error_outline,
      iconColor: Theme.of(context).colorScheme.error,
      title: 'Error!',
      message: error,
      action: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Reset Filters'),
      ),
    );
  }
}

class LibraryNoResultsIndicator extends StatelessWidget {
  final VoidCallback onClearFilters;

  const LibraryNoResultsIndicator({super.key, required this.onClearFilters});

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.filter_alt_off,
      title: 'No matching fics!',
      message: 'Try adjusting your filters or clearing them to see more stories.',
      action: TextButton.icon(
        onPressed: onClearFilters,
        icon: const Icon(Icons.clear),
        label: const Text('Clear Filters'),
      ),
    );
  }
}

class LibraryEmptyIndicator extends StatelessWidget {
  const LibraryEmptyIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppStateView(
      icon: Icons.bookmark_add_outlined,
      title: 'Your library awaits!',
      message: 'No fics in your list yet. Start by adding your favorite stories!',
    );
  }
}
