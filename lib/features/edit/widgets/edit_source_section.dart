import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditSourceSection extends StatelessWidget {
  final FicFormController form;
  final bool isLoading;
  final Future<void> Function(String url) onFetch;

  const EditSourceSection({
    super.key,
    required this.form,
    required this.isLoading,
    required this.onFetch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);

    return EditSection(
      title: "Source",
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          M3ETextFormField(
            controller: form.sourceController,
            label: 'Source URL',
            leading: const Icon(M3EIcons.link_rounded),
            showClearButton: true,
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
          ListenableBuilder(
            listenable: form.sourceController,
            builder: (context, _) => Row(
              spacing: AppSpacing.md,
              children: [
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
                  icon: const Icon(M3EIcons.refresh_rounded),
                  label: const Text('Fetch details'),
                  size: M3EButtonSize.sm,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
