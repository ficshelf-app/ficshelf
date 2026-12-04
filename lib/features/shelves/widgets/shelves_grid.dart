import 'dart:math';

import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:material_ui/material_ui.dart';

/// Shelf cards flow into 1–3 balanced columns.
class ShelvesGrid extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.md;
        const maxWidth = 1400.0;
        final available = min(constraints.maxWidth, maxWidth) - AppSpacing.md * 2;
        final columns = (available / 420).floor().clamp(1, 3);
        final width = (available - gap * (columns - 1)) / columns;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppChrome.shellScrollClearance(context),
          ),
          child: ReadingColumn(
            maxWidth: maxWidth - AppSpacing.md * 2,
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final child in children) SizedBox(width: width, child: child)],
            ),
          ),
        );
      },
    );
  }
}
