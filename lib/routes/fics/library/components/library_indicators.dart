import 'package:ficshelf/components/app_state_view.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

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

@widgetbook.UseCase(name: 'Error', type: LibraryErrorIndicator)
Widget buildLibraryErrorIndicatorUseCase(BuildContext context) {
  return LibraryErrorIndicator(error: 'Failed to fetch fics from the database.', onRetry: () {});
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

@widgetbook.UseCase(name: 'No Results', type: LibraryNoResultsIndicator)
Widget buildLibraryNoResultsIndicatorUseCase(BuildContext context) {
  return LibraryNoResultsIndicator(onClearFilters: () {});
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

@widgetbook.UseCase(name: 'Empty', type: LibraryEmptyIndicator)
Widget buildLibraryEmptyIndicatorUseCase(BuildContext context) {
  return const LibraryEmptyIndicator();
}
