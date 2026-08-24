import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class ErrorStat extends StatelessWidget {
  final String title;

  const ErrorStat({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: .zero,
      shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Icon(Icons.error_outline, size: 40, color: context.primary),
          const SizedBox(width: AppSpacing.lg),
          Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Text(title, style: context.bodyMedium),
              Text("Error", style: context.titleLarge),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
