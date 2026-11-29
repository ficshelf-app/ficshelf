import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class EditSourceSection extends StatelessWidget {
  const new({
    required this.form,
    required this.isLoading,
    required this.fetchError,
    required this.fetchedVia,
    required this.onFetch,
    required this.onPickSourceAndFetch,
    this.onPasteAndFetch,
    super.key,
  });
  final FicFormController form;
  final bool isLoading;
  final String? fetchError;
  final String? fetchedVia;
  final Future<void> Function(String url) onFetch;
  final Future<void> Function(String url) onPickSourceAndFetch;
  final Future<void> Function()? onPasteAndFetch;

  bool get isNew => onPasteAndFetch != null;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);

    return AppSection.titled(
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
                      icon: BusyIcon(
                        busy: isLoading,
                        icon: const Icon(M3EIcons.content_paste, size: AppIconSize.md),
                      ),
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
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: switch (fetchError) {
              final message? => _FetchErrorBanner(message),
              null => const SizedBox(width: double.infinity),
            },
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
                        if (fetchedVia case final via?)
                          _FetchedViaCaption(via).expanded()
                        else if (!isNew)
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
                          onLongPress: form.hasSource && !isLoading
                              ? () => onPickSourceAndFetch(form.sourceController.text)
                              : null,
                          icon: BusyIcon(
                            busy: isLoading,
                            icon: const Icon(M3EIcons.refresh_rounded),
                          ),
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

class _FetchErrorBanner extends StatelessWidget {
  const new(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const .all(AppSpacing.md),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.sm,
          children: [
            Icon(
              M3EIcons.warning_amber_rounded,
              color: scheme.onErrorContainer,
              size: AppIconSize.md,
            ),
            Text(
              message,
              style: theme.typeScale.bodyMedium.copyWith(color: scheme.onErrorContainer),
            ).expanded(),
          ],
        ),
      ),
    );
  }
}

class _FetchedViaCaption extends StatelessWidget {
  const new(this.via);
  final String via;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          Icon(M3EIcons.check_rounded, size: AppIconSize.sm, color: scheme.success),
          Text(
            'Fetched via $via',
            style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
          ).expanded(),
        ],
      ),
    );
  }
}
