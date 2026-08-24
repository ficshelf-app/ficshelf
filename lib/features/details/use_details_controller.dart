import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

typedef DetailsControllerState = ({
  Fic? fic,
  bool isLoading,
  bool isPageReady,
  List<Shelf> shelves,
  bool canDownload,
  bool bookFusionEnabled,
  List<String> tags,
  VoidCallback onManageShelves,
  Future<void> Function(int rating) onRatingChanged,
  void Function(String tag) onTagTapped,
  Future<void> Function(String url) onOpenSource,
  VoidCallback onEditFic,
  VoidCallback onDownload,
});

DetailsControllerState useDetailsController({required String ficId}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final ficHub = getIt<MetadataService>();
  final settings = getIt<Settings>();
  final bookFusionService = getIt<BookFusionService>();
  final shelvesDao = getIt<ShelvesDao>();
  final errorReporter = getIt<ErrorReporter>();

  final ficSnapshot = useStream(useMemoized(() => db.queryFic(ficId).watchSingle(), [ficId]));
  final shelvesSnapshot = useStream(
    useMemoized(() => shelvesDao.queryShelvesForFic(ficId).watch(), [ficId]),
  );

  final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;
  final isPageReady = ficSnapshot.hasData && shelvesSnapshot.hasData && !ficSnapshot.isLoading;
  final shelves = shelvesSnapshot.data ?? const <Shelf>[];
  final fic = ficSnapshot.data;
  final source = ficSnapshot.data?.source;
  final canDownload = !isLoading && source != null && source.isNotEmpty;
  final bookFusionEnabled = useValueListenable(settings.hasBookFusionApiKey);
  final tags = useMemoized(
    () => fic == null ? const <String>[] : [for (final tag in jsonDecode(fic.tags)) tag as String],
    [fic?.tags],
  );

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

      final result = await bookFusionService.uploadFic(download, activeFic, coverBytes: coverBytes);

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

  Future<void> shareDownloadedFic(DownloadedFic download) async {
    try {
      final dir = Directory.systemTemp.createTempSync('ficshelf_');
      final file = File('${dir.path}/${download.fileName}');
      await file.writeAsBytes(download.bytes);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: download.fileName),
      );
      dir.deleteSync(recursive: true);
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: "Unable to share downloaded fic.",
      );
    }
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

  final onManageShelves = useCallback(() async {
    final currentShelfIds = shelves.map((s) => s.id).toList();
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (sheetContext) => ShelfSelectionSheet(initialSelectedShelfIds: currentShelfIds),
    );

    if (result != null) {
      await shelvesDao.setFicShelves(ficId, result);
    }
  }, [context, ficId, shelves]);

  final onRatingChanged = useCallback((int rating) async {
    try {
      await db.updateRating(ficId, rating == 0 ? null : rating);
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: "Error updating rating",
      );
    }
  }, [context, db, ficId]);

  final onTagTapped = useCallback((String tag) {
    context.router.navigate(LibraryRoute(q: tag));
  }, [context]);

  final onOpenSource = useCallback((String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        AppNotifications.showError(context, 'Could not launch $url');
      }
    }
  }, [context]);

  final onEditFic = useCallback(() async {
    await context.router.push(EditRoute(ficId: ficId));
  }, [context, ficId]);

  final onDownload = useCallback(() async {
    final activeSource = source;
    if (activeSource == null) return;

    AppNotifications.showInfo(context, 'Download in progress...', persist: true);

    try {
      final download = await ficHub.downloadFic(Uri.parse(activeSource));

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
            onPressed: () => shareDownloadedFic(download),
          ),
          tertiaryAction: bookFusionEnabled
              ? AppNotificationAction(
                  label: 'Upload to BookFusion',
                  onPressed: () => uploadDownloadedFicToBookFusion(download),
                )
              : null,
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
  }, [context, ficHub, bookFusionEnabled, source]);

  return (
    fic: fic,
    isLoading: isLoading,
    isPageReady: isPageReady,
    shelves: shelves,
    canDownload: canDownload,
    bookFusionEnabled: bookFusionEnabled,
    tags: tags,
    onManageShelves: onManageShelves,
    onRatingChanged: onRatingChanged,
    onTagTapped: onTagTapped,
    onOpenSource: onOpenSource,
    onEditFic: onEditFic,
    onDownload: onDownload,
  );
}
