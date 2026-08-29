import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/download/use_download_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class DownloadScreen extends HookWidget {
  final String ficId;
  final String source;

  const DownloadScreen({super.key, @PathParam() required this.ficId, required this.source});

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final controller = useDownloadController(ficId: ficId, source: source);
    final download = controller.download;

    return Scaffold(
      appBar: AppBar(title: const Text('Download eBook')),
      body: Center(
        child: SingleChildScrollView(
          padding: const .symmetric(horizontal: AppSpacing.xl),
          child: download == null
              ? (controller.errorMessage == null
                    ? _DownloadingView(controller: controller)
                    : _ErrorView(message: controller.errorMessage!, onRetry: controller.onRetry))
              : _ReadyView(controller: controller, formatBytes: _formatBytes),
        ),
      ),
    );
  }
}

/// Cover + title/author block shared by the downloading and ready states.
class _FicHeader extends StatelessWidget {
  final DownloadControllerState controller;

  const _FicHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    final fic = controller.fic;

    return Column(
      crossAxisAlignment: .center,
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        if (fic != null)
          FicCover(fic: fic, width: 200, height: 300, titleFontSize: 14, authorFontSize: 11)
        else
          const _CoverPlaceholder(),
      ],
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    return Container(
      width: 120,
      height: 180,
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: .circular(8)),
      child: Icon(M3EIcons.menu_book_rounded, size: 40, color: scheme.onSurfaceVariant),
    );
  }
}

class _DownloadingView extends StatelessWidget {
  final DownloadControllerState controller;

  const _DownloadingView({required this.controller});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        _FicHeader(controller: controller),
        const SizedBox(height: AppSpacing.xxl),
        Column(
          children: [
            const M3EProgressIndicator.circularWavy(size: 48),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Downloading your eBook…',
              style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Column(
      mainAxisSize: .min,
      children: [
        Icon(M3EIcons.error_outline_rounded, size: 56, color: scheme.error),
        const SizedBox(height: AppSpacing.lg),
        Text('Download failed', style: typeScale.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
          textAlign: .center,
        ),
        const SizedBox(height: AppSpacing.xl),
        M3EButton.tonal(
          onPressed: onRetry,
          child: const Row(
            mainAxisSize: .min,
            children: [Icon(M3EIcons.refresh_rounded, size: 18), SizedBox(width: 8), Text('Retry')],
          ),
        ),
      ],
    );
  }
}

class _ReadyView extends StatelessWidget {
  final DownloadControllerState controller;
  final String Function(int bytes) formatBytes;

  const _ReadyView({required this.controller, required this.formatBytes});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final download = controller.download!;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        _FicHeader(controller: controller),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Icon(M3EIcons.description_rounded, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                download.fileName,
                style: typeScale.bodyMedium,
                maxLines: 2,
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
        Text(
          '${formatBytes(download.bytes.length)} · EPUB',
          style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
        ).paddingOnly(top: AppSpacing.xs, left: AppSpacing.xl + AppSpacing.sm),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: M3EButton.filled(
                onPressed: controller.isWorking ? null : () => controller.onSave(),
                child: const Row(
                  mainAxisSize: .min,
                  children: [
                    Icon(M3EIcons.save_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Save'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: M3EButton.tonal(
                onPressed: controller.isWorking ? null : () => controller.onShare(),
                child: const Row(
                  mainAxisSize: .min,
                  children: [
                    Icon(M3EIcons.ios_share_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Share'),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (controller.bookFusionEnabled) ...[
          const SizedBox(height: AppSpacing.sm),
          M3EButton.text(
            onPressed: controller.isWorking ? null : () => controller.onUploadToBookFusion(),
            child: const Row(
              mainAxisSize: .min,
              children: [
                Icon(M3EIcons.cloud_upload_rounded, size: 18),
                SizedBox(width: 8),
                Text('Upload to BookFusion'),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
