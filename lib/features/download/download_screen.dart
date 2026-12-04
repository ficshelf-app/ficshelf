import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_back_button.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/download/use_download_controller.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class DownloadScreen extends HookWidget {
  const new({@PathParam() required this.ficId, required this.source, super.key});
  final String ficId;
  final String source;

  @override
  Widget build(BuildContext context) {
    final controller = useDownloadController(ficId: ficId, source: source);

    return Scaffold(
      appBar: const M3EAppBar.top(leading: AppBackButton(), title: Text('Download eBook')),
      body: DownloadBody(controller: controller, ficId: ficId),
    );
  }
}

class DownloadBody extends StatelessWidget {
  const new({required this.controller, this.ficId, super.key});
  final DownloadControllerState controller;
  final String? ficId;

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final download = controller.download;
    final error = controller.errorMessage;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reduceMotion ? Duration.zero : AppMotion.medium;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const .all(AppSpacing.xl),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (download == null && error != null) {
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: _ErrorView(message: error, onRetry: controller.onRetry),
                );
              }

              final wide = constraints.maxWidth >= 680;
              final status = AnimatedSwitcher(
                duration: switchDuration,
                switchInCurve: AppMotion.curve,
                switchOutCurve: Curves.easeIn,
                child: download == null
                    ? _DownloadingStatus(key: const ValueKey('downloading'), centered: !wide)
                    : _ReadyActions(
                        key: const ValueKey('ready'),
                        controller: controller,
                        formatBytes: _formatBytes,
                        topPadding: wide ? AppSpacing.md : AppSpacing.xl,
                      ),
              );

              if (wide) {
                final fic = controller.fic;
                final theme = M3ETheme.of(context);
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Row(
                    spacing: AppSpacing.xxl,
                    children: [
                      _FicHeader(controller: controller, ficId: ficId),
                      Expanded(
                        child: Column(
                          mainAxisSize: .min,
                          crossAxisAlignment: .stretch,
                          children: [
                            if (fic != null) ...[
                              Text(
                                fic.title,
                                style: theme.typeScale.headlineSmall.copyWith(
                                  fontWeight: .w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 2,
                                overflow: .ellipsis,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                fic.author,
                                style: theme.typeScale.bodyMedium.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: .ellipsis,
                              ),
                            ],
                            status,
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  children: [
                    _FicHeader(controller: controller, ficId: ficId),
                    status,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FicHeader extends StatelessWidget {
  const new({required this.controller, this.ficId});
  final DownloadControllerState controller;
  final String? ficId;

  @override
  Widget build(BuildContext context) {
    final fic = controller.fic;
    final cover = fic != null ? FicCover(fic: fic, width: 200) : FicCover.placeholder(200);
    final heroFicId = fic?.id ?? ficId;

    return Column(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        if (heroFicId != null) buildDownloadCoverHero(ficId: heroFicId, child: cover) else cover,
      ],
    );
  }
}

class _DownloadingStatus extends StatelessWidget {
  const new({this.centered = true, super.key});
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Padding(
      padding: .only(top: centered ? AppSpacing.xxl : AppSpacing.lg),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: centered ? .center : .stretch,
        children: [
          SizedBox(
            width: centered ? 200 : double.infinity,
            child: const M3EProgressIndicator.linearWavy(semanticsLabel: 'Downloading your eBook'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Downloading your eBook…',
            style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const new({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppStateView.error(
      title: "Couldn't download the ebook",
      message: message,
      onRetry: onRetry,
      compact: true,
    );
  }
}

class _ReadyActions extends StatelessWidget {
  const new({
    required this.controller,
    required this.formatBytes,
    this.topPadding = AppSpacing.xl,
    super.key,
  });
  final DownloadControllerState controller;
  final String Function(int bytes) formatBytes;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final download = controller.download!;
    final stage = controller.bookFusionStage;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: .only(top: topPadding),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Icon(
                M3EIcons.description_rounded,
                size: AppIconSize.md,
                color: scheme.onSurfaceVariant,
              ),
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
                child: M3EButton.icon(
                  onPressed: controller.isWorking ? null : controller.onSave,
                  icon: const Icon(M3EIcons.save_rounded),
                  label: const Text('Save'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: M3EButton.icon(
                  onPressed: controller.isWorking ? null : controller.onShare,
                  icon: const Icon(M3EIcons.ios_share_rounded),
                  label: const Text('Share'),
                ),
              ),
            ],
          ),
          if (controller.bookFusionEnabled) ...[
            const SizedBox(height: AppSpacing.sm),
            M3EButton.icon(
              style: .text,
              onPressed: controller.isWorking ? null : controller.onUploadToBookFusion,
              icon: BusyIcon(busy: stage != null, icon: const Icon(M3EIcons.cloud_upload_rounded)),
              label: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : AppMotion.short,
                child: Text(stage ?? 'Upload to BookFusion', key: ValueKey(stage)),
              ),
            ),
            AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : AppMotion.short,
              transitionBuilder: (child, animation) => SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
              child: stage == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: const ValueKey('bookfusion-progress'),
                      padding: const .only(top: AppSpacing.xs),
                      child: M3EProgressIndicator.linearWavy(semanticsLabel: stage),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
