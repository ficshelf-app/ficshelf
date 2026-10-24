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
/// Link intake for AO3, FanFiction.net and SIYE, with a manual entry route
/// for offline or untracked stories.
class FicAddDialog extends HookWidget {
  const new({super.key});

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

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const .fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.md),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                padding: const .all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: .circular(AppRadius.md),
                ),
                child: Icon(M3EIcons.add_link, color: scheme.onPrimaryContainer, size: 22),
              ),
              Text(
                'Add Fanfiction',
                style: typeScale.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const .symmetric(horizontal: AppSpacing.lg),
          child: M3ETextField(
            controller: urlController,
            label: 'Story URL',
            supportingText: 'AO3, FanFiction.net and SIYE links',
            keyboardType: TextInputType.url,
            errorText: urlError.value,
            leading: Icon(M3EIcons.link, color: scheme.primary),
            onSubmitted: (_) => submit(),
            trailing: isUrlEmpty.value
                ? M3EIconButton(
                    icon: const Icon(M3EIcons.content_paste, size: 20),
                    tooltip: 'Paste from clipboard',
                    onPressed: onPaste,
                    variant: .standard,
                  )
                : M3EIconButton(
                    icon: const Icon(M3EIcons.clear, size: 18),
                    tooltip: 'Clear input',
                    onPressed: () {
                      urlController.clear();
                      HapticFeedback.selectionClick();
                    },
                    variant: .standard,
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant.alphaPercent(20))),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
          ),
          child: Row(
            children: [
              M3EButton.icon(
                style: .text,
                size: .md,
                icon: const Icon(M3EIcons.edit_note, size: 18),
                label: const Text('Enter Manually'),
                onPressed: enterManually,
              ),
              const Spacer(),
              M3EButton.icon(
                size: .md,
                icon: const Icon(M3EIcons.arrow_forward, size: 18),
                label: const Text('Fetch Details'),
                onPressed: submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
