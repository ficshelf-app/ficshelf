import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditSourceSection extends StatelessWidget {
  const new({
    required this.form,
    required this.isLoading,
    required this.onFetch,
    this.onPasteAndFetch,
    super.key,
  });
  final FicFormController form;
  final bool isLoading;
  final Future<void> Function(String url) onFetch;
  final Future<void> Function()? onPasteAndFetch;

  bool get isNew => onPasteAndFetch != null;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);

    return EditSection(
      title: 'Source',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          ListenableBuilder(
            listenable: form.sourceController,
            builder: (context, _) => M3ETextFormField(
              controller: form.sourceController,
              label: 'Source URL',
              leading: const Icon(M3EIcons.link_rounded),
              showClearButton: true,
              trailing: isNew && !form.hasSource
                  ? M3EIconButton(
                      icon: isLoading
                          ? const M3ELoadingIndicator(size: 24)
                          : const Icon(M3EIcons.content_paste, size: AppIconSize.md),
                      tooltip: 'Paste link and fetch details',
                      onPressed: isLoading ? null : onPasteAndFetch,
                      variant: .standard,
                    )
                  : null,
              validator: (value) {
                if (value == null || value.isEmpty) return null;
                if (!value.startsWith('http://') && !value.startsWith('https://')) {
                  return 'URL must start with http:// or https://';
                }
                final uri = Uri.tryParse(value);
                if (uri == null || !uri.hasAbsolutePath) {
                  return 'Please enter a valid URL';
                }
                return null;
              },
            ),
          ),
          ListenableBuilder(
            listenable: form.sourceController,
            builder: (context, _) => AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: isNew && !form.hasSource
                  ? const SizedBox(width: double.infinity)
                  : Row(
                      spacing: AppSpacing.md,
                      mainAxisAlignment: .end,
                      children: [
                        if (!isNew)
                          Text(
                            'Replaces title, author, tags and counts below.',
                            style: theme.typeScale.bodySmall.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ).expanded(),
                        M3EButton.icon(
                          onPressed: form.hasSource && !isLoading
                              ? () => onFetch(form.sourceController.text)
                              : null,
                          icon: isLoading
                              ? const M3ELoadingIndicator(size: 24)
                              : const Icon(M3EIcons.refresh_rounded),
                          label: const Text('Fetch details'),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
