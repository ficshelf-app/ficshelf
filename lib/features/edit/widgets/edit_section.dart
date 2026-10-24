import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:material_ui/material_ui.dart';

class EditSection extends StatelessWidget {
  final String title;
  final Widget child;

  const EditSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: AppSectionHeader(title: title),
      child: child.paddingSymmetric(horizontal: AppSpacing.lg),
    );
  }
}
