import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shelf cards flow into 1–3 balanced columns.
class ShelvesGrid extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: .topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const gap = AppSpacing.md;
            final available = constraints.maxWidth - AppSpacing.md * 2;
            final columns = (available / 420).floor().clamp(1, 3);
            final width = (available - gap * (columns - 1)) / columns;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppChrome.shellScrollClearance(context),
              ),
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [for (final child in children) SizedBox(width: width, child: child)],
              ),
            );
          },
        ),
      ),
    );
  }
}
