import 'package:material_ui/material_ui.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';

class AppSection extends StatelessWidget {
  final Widget header;
  final Widget child;

  const AppSection({super.key, required this.header, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        header,
        child,
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }
}
