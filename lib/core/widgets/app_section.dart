import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:material_ui/material_ui.dart';

class AppSection extends StatelessWidget {
  const new({required this.header, required this.child, super.key});

  factory titled({required String title, required Widget child, Key? key}) => AppSection(
    key: key,
    header: AppSectionHeader(title: title),
    child: Padding(
      padding: const .symmetric(horizontal: AppSpacing.lg),
      child: child,
    ),
  );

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
