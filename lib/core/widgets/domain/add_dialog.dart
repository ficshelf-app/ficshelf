import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// A Material 3 Expressive bottom sheet for adding fanfiction to the library.
///
/// Features platform source indicators (AO3, FanFiction.net, SIYE),
/// instant link intake, and a dedicated manual entry route for offline/untracked stories.
class FicAddDialog extends HookWidget {
  const FicAddDialog({super.key});

  /// Presents the add dialog as an M3E bottom sheet.
  static Future<void> show(BuildContext context) async {
    await showM3EModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => const FicAddDialog(),
    );
  }

  String? _validate(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) {
      return 'Please enter or paste a story link';
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'URL must start with http:// or https://';
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority) {
      return 'Please enter a valid web URL';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final errorReporter = getIt<ErrorReporter>();

    final urlController = useTextEditingController();
    final urlError = useState<String?>(null);
    final isUrlEmpty = useState<bool>(true);

    useEffect(() {
      void listener() {
        isUrlEmpty.value = urlController.text.trim().isEmpty;
        if (urlError.value != null && !isUrlEmpty.value) {
          urlError.value = null;
        }
      }

      urlController.addListener(listener);
      return () => urlController.removeListener(listener);
    }, [urlController]);

    Future<void> onPaste() async {
      try {
        final data = await Clipboard.getData('text/plain');
        if (data != null && data.text != null) {
          urlController.text = data.text!.trim();
          urlError.value = null;
          await HapticFeedback.selectionClick();
        }
      } catch (e, stackTrace) {
        if (context.mounted) {
          errorReporter.handle(
            e,
            stackTrace,
            context: context,
            message: 'Error pasting from clipboard',
          );
        }
      }
    }

    void submit() {
      final error = _validate(urlController.text);
      if (error != null) {
        urlError.value = error;
        HapticFeedback.vibrate();
        return;
      }
      HapticFeedback.mediumImpact();
      final url = urlController.text.trim();
      Navigator.of(context).pop();
      context.router.push(AddRoute(url: url));
    }

    void enterManually() {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop();
      context.router.push(AddRoute());
    }

    final intakeBody = Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        M3ETextField(
          controller: urlController,
          label: 'Story URL',
          placeholder: 'https://archiveofourown.org/works/...',
          keyboardType: TextInputType.url,
          errorText: urlError.value,
          leading: Icon(M3EIcons.link, color: scheme.primary),
          onSubmitted: (_) => submit(),
          trailing: !isUrlEmpty.value
              ? M3EIconButton(
                  icon: const Icon(M3EIcons.clear, size: 18),
                  tooltip: 'Clear input',
                  onPressed: () {
                    urlController.clear();
                    HapticFeedback.selectionClick();
                  },
                  variant: .standard,
                )
              : M3EIconButton(
                  icon: const Icon(M3EIcons.content_paste, size: 20),
                  tooltip: 'Paste from clipboard',
                  onPressed: onPaste,
                  variant: .standard,
                ),
        ),

        const SizedBox(height: AppSpacing.sm),

        Padding(
          padding: const .symmetric(horizontal: AppSpacing.xs),
          child: Row(
            children: [
              Text(
                'Supported:',
                style: typeScale.labelSmall.copyWith(
                  color: scheme.onSurfaceVariant.alphaPercent(80),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _SourceTag(label: 'AO3', scheme: scheme, typeScale: typeScale),
                    _SourceTag(label: 'FFN', scheme: scheme, typeScale: typeScale),
                    _SourceTag(label: 'SIYE', scheme: scheme, typeScale: typeScale),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.sm,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const .all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(M3EIcons.add_link, color: scheme.onPrimaryContainer, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(
                        'Add Fanfiction',
                        style: typeScale.titleLarge.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Import via link or enter details manually',
                        style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            intakeBody,
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: M3EButton.icon(
                    style: M3EButtonStyle.text,
                    onPressed: enterManually,
                    icon: const Icon(M3EIcons.edit_note, size: 18),
                    label: const Text(
                      'Enter Manually',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: M3EButton.filled(
                    onPressed: submit,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Add to Library',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: AppSpacing.xs),
                        Icon(M3EIcons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTag extends StatelessWidget {
  final String label;
  final M3EColorScheme scheme;
  final M3ETypeScale typeScale;

  const _SourceTag({required this.label, required this.scheme, required this.typeScale});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: AppSpacing.xs + 2, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: typeScale.labelSmall.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
