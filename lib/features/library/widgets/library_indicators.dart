import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryErrorIndicator extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const LibraryErrorIndicator({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: M3EIcons.error_outline,
      iconColor: M3ETheme.of(context).colorScheme.error,
      title: 'Error!',
      message: error,
      action: M3EButton.icon(
        style: M3EButtonStyle.text,
        icon: const Icon(M3EIcons.refresh),
        label: const Text('Reset Filters'),
        onPressed: onRetry,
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
      icon: M3EIcons.filter_alt_off,
      title: 'No matching fics!',
      message: 'Try adjusting your filters or clearing them to see more stories.',
      action: M3EButton.icon(
        style: M3EButtonStyle.text,
        icon: const Icon(M3EIcons.clear),
        label: const Text('Clear Filters'),
        onPressed: onClearFilters,
      ),
    );
  }
}

class LibraryEmptyIndicator extends StatelessWidget {
  const LibraryEmptyIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppStateView(
      icon: M3EIcons.bookmark_add_outlined,
      title: 'Your library awaits!',
      message: 'No fics in your list yet. Start by adding your favorite stories!',
    );
  }
}
