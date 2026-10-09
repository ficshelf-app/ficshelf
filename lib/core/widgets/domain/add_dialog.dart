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

/// A Material 3 Expressive dialog and bottom sheet for adding fanfiction to the library.
///
/// Features automatic clipboard URL detection on launch, platform source indicators
/// (AO3, FanFiction.net, Royal Road, Wattpad), instant one-tap link intake, and a dedicated
/// manual entry route for offline/untracked stories.
class FicAddDialog extends HookWidget {
  final bool isSheet;

  const FicAddDialog({super.key, this.isSheet = false});

  /// Presents the add dialog adaptively: as an M3E bottom sheet on compact mobile
  /// screens (<600dp width) and as a centered [M3EDialog] on larger viewports.
  static Future<void> show(BuildContext context) async {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 600) {
      await showM3EModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => const FicAddDialog(isSheet: true),
      );
    } else {
      await M3EDialog.show<void>(
        context,
        dialog: const M3ESurface(child: FicAddDialog(isSheet: false)),
      );
    }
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

  static String? detectArchivePlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('archiveofourown.org')) return 'Archive of Our Own';
    if (lower.contains('fanfiction.net')) return 'FanFiction.net';
    if (lower.contains('siye.co.uk')) return 'SIYE';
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
    final clipboardUrl = useState<String?>(null);
    final clipboardDismissed = useState<bool>(false);
    final isUrlEmpty = useState<bool>(true);

    // Track text changes to toggle clear button & clear active validation errors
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

    // Inspect clipboard automatically on open
    useEffect(() {
      Future<void> probeClipboard() async {
        try {
          final data = await Clipboard.getData('text/plain');
          final rawText = data?.text?.trim();
          if (rawText != null &&
              (rawText.startsWith('http://') || rawText.startsWith('https://'))) {
            final uri = Uri.tryParse(rawText);
            if (uri != null && uri.hasAuthority) {
              clipboardUrl.value = rawText;
            }
          }
        } catch (_) {
          // Clipboard may be restricted or empty; silently ignore
        }
      }

      probeClipboard();
      return null;
    }, const []);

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

    void useDetectedClipboard(String url) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      context.router.push(AddRoute(url: url));
    }

    void pasteDetectedToField(String url) {
      HapticFeedback.selectionClick();
      urlController.text = url;
      clipboardDismissed.value = true;
    }

    final detectedUrl = clipboardUrl.value;
    final showClipboardHero = detectedUrl != null && !clipboardDismissed.value && isUrlEmpty.value;
    final detectedPlatform = detectedUrl != null ? detectArchivePlatform(detectedUrl) : null;

    final intakeBody = Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        if (showClipboardHero) ...[
          Container(
            padding: const .all(AppSpacing.md),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.alphaPercent(35),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: scheme.primary.alphaPercent(20)),
            ),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const .all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(M3EIcons.auto_awesome, size: 16, color: scheme.onPrimary),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Link detected on clipboard',
                        style: typeScale.labelLarge.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (detectedPlatform != null)
                      Container(
                        padding: const .symmetric(horizontal: AppSpacing.sm, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primary.alphaPercent(12),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Text(
                          detectedPlatform,
                          style: typeScale.labelSmall.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    M3EIconButton(
                      icon: const Icon(M3EIcons.close, size: 18),
                      tooltip: 'Dismiss clipboard preview',
                      onPressed: () => clipboardDismissed.value = true,
                      variant: .standard,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  detectedUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typeScale.bodySmall.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    M3EButton.text(
                      onPressed: () => pasteDetectedToField(detectedUrl),
                      child: const Text('Edit in Field'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    M3EButton.filled(
                      onPressed: () => useDetectedClipboard(detectedUrl),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(M3EIcons.arrow_forward, size: 16),
                          SizedBox(width: AppSpacing.xs),
                          Text('Import Now'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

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

        // Supported source indicators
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

    if (isSheet) {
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

    return M3EDialog(
      scrollController: ScrollController(),
      icon: Container(
        padding: const .all(AppSpacing.sm),
        decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
        child: Icon(M3EIcons.add_link, color: scheme.onPrimaryContainer, size: 28),
      ),
      title: 'Add Fanfiction',
      subhead: 'Paste a link to import metadata and chapters automatically',
      content: intakeBody,
      actions: [
        M3EButton.icon(
          style: M3EButtonStyle.text,
          onPressed: enterManually,
          icon: const Icon(M3EIcons.edit_note, size: 18),
          label: const Text('Enter Manually'),
        ),
        M3EButton.filled(
          onPressed: submit,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Add to Library'),
              SizedBox(width: AppSpacing.xs),
              Icon(M3EIcons.arrow_forward, size: 18),
            ],
          ),
        ),
      ],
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
