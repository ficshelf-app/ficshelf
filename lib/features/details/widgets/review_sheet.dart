import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ReviewSheet extends HookWidget {
  const new({required this.review, required this.onSave, super.key});
  final String review;
  final Future<bool> Function(String review) onSave;

  @override
  Widget build(BuildContext context) {
    final textController = useTextEditingController(text: review);
    useListenable(textController);
    final isSaving = useState(false);

    Future<void> save() async {
      isSaving.value = true;
      var saved = false;
      try {
        saved = await onSave(textController.text);
        if (saved && context.mounted) Navigator.of(context).pop();
      } finally {
        if (!saved && context.mounted) isSaving.value = false;
      }
    }

    return DiscardGuard(
      isDirty: textController.text.trim() != review.trim(),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          const SheetTitle('Review & notes'),
          M3ETextFormField(
            controller: textController,
            label: 'Review',
            placeholder: 'What did you think of this fic?',
            minLines: 3,
            maxLines: 5,
            autofocus: true,
          ).paddingLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          SheetActionBar(
            secondary: M3EButton(
              style: .text,
              size: .md,
              onPressed: isSaving.value ? null : () => Navigator.of(context).maybePop(),
              child: const Text('Cancel'),
            ),
            primary: M3EButton(
              size: .md,
              onPressed: isSaving.value ? null : save,
              child: const Text('Save note'),
            ),
          ),
        ],
      ),
    );
  }
}
