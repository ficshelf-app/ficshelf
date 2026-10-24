import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class AppSection extends StatelessWidget {
  const new({required this.header, required this.child, super.key});
  final Widget header;
  final Widget child;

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
