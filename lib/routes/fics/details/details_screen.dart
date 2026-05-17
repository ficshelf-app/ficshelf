import 'dart:convert';
import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/components/read_progress_control.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/details/components/details_header_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_metadata_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_review_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_summary_section.dart';
import 'package:ficshelf/routes/settings/components/integration_settings_dialogs.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/kindle_email_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_plus/share_plus.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  final String ficId;

  const DetailsScreen({super.key, @PathParam() required this.ficId});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final ficHub = getIt<MetadataService>();
    final settings = getIt<Settings>();
    final bookFusionService = getIt<BookFusionService>();
    final kindleEmailService = getIt<KindleEmailService>();
    final shelvesDao = getIt<ShelvesDao>();
    final errorReporter = getIt<ErrorReporter>();

    final ficSnapshot = useStream(useMemoized(() => db.queryFic(ficId).watchSingle(), [ficId]));
    final shelvesSnapshot = useStream(
      useMemoized(() => shelvesDao.queryShelvesForFic(ficId).watch(), [ficId]),
    );

    final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;
    final isPageReady = ficSnapshot.hasData && shelvesSnapshot.hasData && !ficSnapshot.isLoading;
    final shelves = shelvesSnapshot.data ?? [];
    final fic = ficSnapshot.data;
    final source = ficSnapshot.data?.source;
    final canDownload = !isLoading && source != null && source.isNotEmpty;
    final bookFusionSettings = useValueListenable(settings.bookFusion);
    final kindleEmailSettings = useValueListenable(settings.kindleEmail);

    Future<void> shareDownloadedFic(DownloadedFic download) async {
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                download.bytes,
                mimeType: 'application/epub+zip',
                name: download.fileName,
              ),
            ],
            fileNameOverrides: [download.fileName],
          ),
        );
      } catch (e, stackTrace) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context.mounted ? context : null,
          message: "Unable to share downloaded fic.",
        );
      }
    }

    Future<void> uploadDownloadedFicToBookFusion(DownloadedFic download) async {
      final activeFic = fic;
      if (activeFic == null) return;

      try {
        AppNotifications.showInfo(context, 'Uploading to BookFusion...', persist: true);

        Uint8List? coverBytes;
        try {
          coverBytes = await renderFicCoverPng(context, activeFic);
        } catch (e, stackTrace) {
          errorReporter.log(e, stackTrace);
        }

        final result = await bookFusionService.uploadFic(
          download,
          activeFic,
          coverBytes: coverBytes,
        );

        if (!context.mounted) return;

        final uploadState = result.alreadyExisted ? 'Updated in' : 'Uploaded to';
        final coverState = result.coverUploaded ? '' : ' without cover';
        AppNotifications.showSuccess(context, '$uploadState BookFusion$coverState.');
      } catch (e, stackTrace) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context.mounted ? context : null,
          message: 'Unable to upload to BookFusion.',
        );
      }
    }

    Future<void> sendDownloadedFicToKindle(DownloadedFic download) async {
      final activeFic = fic;
      if (activeFic == null) return;

      try {
        AppNotifications.showInfo(context, 'Sending to Kindle...', persist: true);
        await kindleEmailService.sendFic(download, activeFic);

        if (!context.mounted) return;
        AppNotifications.showSuccess(context, 'Fic sent to Kindle.');
      } catch (e, stackTrace) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context.mounted ? context : null,
          message: 'Unable to send to Kindle.',
        );
      }
    }

    Future<void> showShareDestinations(DownloadedFic download) async {
      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(
                'Share eBook',
                style: sheetContext.titleLarge?.copyWith(fontWeight: .bold),
              ).paddingSymmetric(horizontal: AppSpacing.lg),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: const Icon(Icons.ios_share_rounded),
                title: const Text('System Share'),
                subtitle: const Text('Open the built-in share sheet'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  shareDownloadedFic(download);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cloud_upload_rounded),
                title: const Text('BookFusion'),
                subtitle: Text(bookFusionSettings.hasApiKey ? 'Upload EPUB' : 'Configure API key'),
                trailing: bookFusionSettings.hasApiKey ? null : const Icon(Icons.settings_rounded),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (bookFusionSettings.hasApiKey) {
                    uploadDownloadedFicToBookFusion(download);
                  } else {
                    showBookFusionSettingsDialog(context, settings);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.tablet_mac_rounded),
                title: const Text('Kindle'),
                subtitle: Text(
                  kindleEmailSettings.isConfigured
                      ? 'Email EPUB to ${kindleEmailSettings.kindleEmail}'
                      : 'Configure SMTP settings',
                ),
                trailing: kindleEmailSettings.isConfigured
                    ? null
                    : const Icon(Icons.settings_rounded),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (kindleEmailSettings.isConfigured) {
                    sendDownloadedFicToKindle(download);
                  } else {
                    showKindleEmailSettingsDialog(context, settings);
                  }
                },
              ),
              SizedBox(height: MediaQuery.paddingOf(sheetContext).bottom + AppSpacing.lg),
            ],
          );
        },
      );
    }

    Future<void> saveDownloadedFic(DownloadedFic download) async {
      try {
        final path = await ficHub.saveDownloadedFic(download);

        if (!context.mounted) return;

        if (path != null && path.isNotEmpty) {
          AppNotifications.showSuccess(context, 'Fic saved to $path');
        } else {
          AppNotifications.showInfo(context, 'Save cancelled.');
        }
      } catch (e, stackTrace) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context.mounted ? context : null,
          message: "Unable to save downloaded fic.",
        );
      }
    }

    Future<void> manageShelves() async {
      final currentShelfIds = shelves.map((s) => s.id).toList();
      final result = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => ShelfSelectionSheet(initialSelectedShelfIds: currentShelfIds),
      );

      if (result != null) {
        await shelvesDao.setFicShelves(ficId, result);
      }
    }

    final tags = useMemoized(() => fic == null ? [] : jsonDecode(fic.tags), [fic?.tags]);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: .only(bottom: MediaQuery.paddingOf(context).bottom + 76),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: .stretch,
          children: AnimateList(
            interval: 50.ms,
            effects: [
              const FadeEffect(duration: Duration(milliseconds: 400)),
              const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
            ],
            children: [
              DetailsHeaderSection(
                isLoading: isLoading,
                fic: fic,
                shelves: shelves,
                manageShelves: manageShelves,
              ),

              AppSection(
                header: const AppSectionHeader(title: "Reading Progress"),
                child: isLoading
                    ? const CustomShimmer(
                        height: 32,
                        width: .infinity,
                      ).paddingHorizontal(AppSpacing.md)
                    : ReadProgressControl(fic: fic!).paddingHorizontal(AppSpacing.md),
              ),

              const SizedBox(height: 16),

              DetailsSummarySection(isLoading: isLoading, fic: fic),

              const SizedBox(height: 16),

              DetailsReviewSection(isLoading: isLoading, fic: fic, ficId: ficId),

              const SizedBox(height: 16),

              if (isLoading || (tags.isNotEmpty == true))
                AppSection(
                  header: const AppSectionHeader(title: "Tags"),
                  child: Card(
                    margin: const .symmetric(horizontal: AppSpacing.sm),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        isLoading
                            ? const Wrap(
                                spacing: AppSpacing.xs,
                                children: [
                                  CustomShimmer(height: 24, width: 80, radius: 16),
                                  CustomShimmer(height: 24, width: 60, radius: 16),
                                  CustomShimmer(height: 24, width: 100, radius: 16),
                                ],
                              )
                            : Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  for (final tag in jsonDecode(fic!.tags))
                                    ActionChip(
                                      label: Text(
                                        tag,
                                        style: const TextStyle(fontSize: AppTypeScale.label),
                                      ),
                                      labelStyle: context.bodySmall?.copyWith(
                                        color: context.semanticColors.metadata.color,
                                      ),
                                      onPressed: () =>
                                          context.router.navigate(LibraryRoute(q: tag)),
                                      visualDensity: .compact,
                                      materialTapTargetSize: .shrinkWrap,
                                      side: .none,
                                      padding: const .symmetric(
                                        horizontal: AppSpacing.xs,
                                        vertical: 0,
                                      ),
                                      backgroundColor: context.surface.alphaPercent(59),
                                    ),
                                ],
                              ),
                      ],
                    ).paddingAll(AppSpacing.md),
                  ),
                ),

              const SizedBox(height: 16),

              DetailsMetadataSection(isLoading: isLoading, fic: fic),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AnimatedStickyActionBar(
        visible: isPageReady,
        actions: [
          if (canDownload)
            StickyActionBarAction(
              label: 'Download eBook',
              icon: Icons.download_rounded,
              onPressed: () async {
                AppNotifications.showInfo(context, 'Download in progress...', persist: true);

                try {
                  final download = await ficHub.downloadFic(.parse(source));

                  if (context.mounted) {
                    AppNotifications.showSuccess(
                      context,
                      'Download ready',
                      primaryAction: AppNotificationAction(
                        label: 'Save',
                        onPressed: () => saveDownloadedFic(download),
                      ),
                      secondaryAction: AppNotificationAction(
                        label: 'Share',
                        onPressed: () => showShareDestinations(download),
                      ),
                    );
                  }
                } catch (e, stackTrace) {
                  errorReporter.handle(
                    e,
                    stackTrace,
                    context: context.mounted ? context : null,
                    message: 'Failed to download fic.\n$e',
                  );
                }
              },
              variant: .tonal,
              flex: 6,
            ),
          StickyActionBarAction(
            label: 'Edit',
            icon: Icons.edit_rounded,
            onPressed: () async {
              await context.router.push(EditRoute(ficId: ficId));
            },
            flex: canDownload ? 4 : 1,
          ),
        ],
      ),
    );
  }
}
