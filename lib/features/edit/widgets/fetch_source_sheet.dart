import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/features/edit/fetch_source_label.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FetchSourceSheet extends StatelessWidget {
  const new({required this.sources, required this.site, super.key});
  final List<FicSource> sources;
  final Site site;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        const SheetTitle('Fetch from'),
        M3EList.scrollable(
          shrinkWrap: true,
          itemCount: sources.length,
          color: scheme.surfaceContainerHigh,
          innerRadius: AppRadius.cornerJoin,
          margin: const .fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.lg),
          padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          semanticLabelBuilder: (index) => fetchSourceLabel(sources[index], site),
          onTap: (index) => Navigator.pop(context, sources[index]),
          itemBuilder: (context, index) =>
              M3EListItem(headline: fetchSourceLabel(sources[index], site)),
        ),
      ],
    );
  }
}
