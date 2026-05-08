import 'package:flutter/material.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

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

@widgetbook.UseCase(name: 'Default', type: AppSection)
Widget buildAppSectionUseCase(BuildContext context) {
  return AppSection(
    header: const Text(
      'Section Header',
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
    child: Container(
      color: Colors.blue.withAlpha(50),
      height: 100,
      width: double.infinity,
      child: const Center(child: Text('Section Content')),
    ),
  );
}
