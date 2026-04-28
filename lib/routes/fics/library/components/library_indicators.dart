import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class LibraryErrorIndicator extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const LibraryErrorIndicator({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
          mainAxisAlignment: .center,
          children: [
            Icon(Icons.error_outline, size: 120, color: context.colorScheme.error)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(duration: 2.seconds, color: context.colorScheme.error.alphaPercent(16))
                .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
            const SizedBox(height: 24),
            Text("Error!", style: context.headlineSmall, textAlign: .center),
            const SizedBox(height: 8),
            Text(
              error,
              style: context.bodyLarge,
              textAlign: .center,
            ).paddingSymmetric(horizontal: 24),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Reset Filters"),
            ),
          ],
        )
        .toCenter()
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
  }
}

@widgetbook.UseCase(name: 'Error', type: LibraryErrorIndicator)
Widget buildLibraryErrorIndicatorUseCase(BuildContext context) {
  return LibraryErrorIndicator(
    error: 'Failed to fetch fics from the database.',
    onRetry: () {},
  );
}


class LibraryNoResultsIndicator extends StatelessWidget {
  final VoidCallback onClearFilters;

  const LibraryNoResultsIndicator({super.key, required this.onClearFilters});

  @override
  Widget build(BuildContext context) {
    return Column(
          mainAxisAlignment: .center,
          children: [
            Icon(Icons.filter_alt_off, size: 120, color: context.primary.alphaPercent(50))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(duration: 2.seconds, color: context.primary.alphaPercent(16))
                .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
            const SizedBox(height: 24),
            Text("No matching fics!", style: context.headlineSmall, textAlign: .center),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters or clearing them to see more stories.',
              style: context.bodyLarge,
              textAlign: .center,
            ).paddingSymmetric(horizontal: 24),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.clear),
              label: const Text("Clear Filters"),
            ),
          ],
        )
        .toCenter()
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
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
    return Column(
          mainAxisAlignment: .center,
          children: [
            Icon(Icons.bookmark_add_outlined, size: 120, color: context.primary.alphaPercent(50))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(duration: 2.seconds, color: context.primary.alphaPercent(16))
                .moveY(begin: -4, end: 4, duration: 2.seconds, curve: Curves.easeInOut),
            const SizedBox(height: 24),
            Text("Your library awaits!", style: context.headlineSmall, textAlign: .center),
            const SizedBox(height: 8),
            Text(
              'No fics in your list yet. Start by adding your favorite stories!',
              style: context.bodyLarge,
              textAlign: .center,
            ).paddingSymmetric(horizontal: 24),
          ],
        )
        .toCenter()
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
  }
}

@widgetbook.UseCase(name: 'Empty', type: LibraryEmptyIndicator)
Widget buildLibraryEmptyIndicatorUseCase(BuildContext context) {
  return const LibraryEmptyIndicator();
}

