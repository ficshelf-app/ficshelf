import 'dart:io';
import 'dart:typed_data';

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

typedef DownloadControllerState = ({
  Fic? fic,
  bool isDownloading,
  bool isWorking,
  DownloadedFic? download,
  String? errorMessage,
  bool bookFusionEnabled,
  Future<void> Function() onSave,
  Future<void> Function() onShare,
  Future<void> Function() onUploadToBookFusion,
  VoidCallback onRetry,
});

String _displayPath(String path) {
  final uri = Uri.tryParse(path);
  return uri != null && uri.isScheme('file') ? uri.toFilePath() : path;
}

DownloadControllerState useDownloadController({required String ficId, required String source}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final ficHub = getIt<MetadataService>();
  final settings = getIt<Settings>();
  final bookFusionService = getIt<BookFusionService>();
  final errorReporter = getIt<ErrorReporter>();

  final ficSnapshot = useStream(useMemoized(() => db.queryFic(ficId).watchSingleOrNull(), [ficId]));
  final fic = ficSnapshot.data;
  final bookFusionEnabled = useValueListenable(settings.hasBookFusionApiKey);

  final download = useState<DownloadedFic?>(null);
  final errorMessage = useState<String?>(null);
  final isWorking = useState(false);
  final attempt = useState(0);

  useEffect(() {
    var cancelled = false;
    download.value = null;
    errorMessage.value = null;

    () async {
      try {
        final fic = await db.queryFic(ficId).getSingleOrNull();
        final cover = fic == null ? null : await renderFicCoverPng(fic, width: 800, height: 1200);
        final result = await ficHub.downloadFic(Uri.parse(source), coverImage: cover);
        if (cancelled) return;
        download.value = result;
      } catch (e, stackTrace) {
        if (cancelled) return;
        errorReporter.log(e, stackTrace);
        errorMessage.value = '$e';
      }
    }();

    return () {
      cancelled = true;
    };
  }, [source, attempt.value]);

  Future<void> onSave() async {
    final current = download.value;
    if (current == null || isWorking.value) return;
    isWorking.value = true;
    try {
      final path = await ficHub.saveDownloadedFic(current);

      if (!context.mounted) return;

      if (path != null && path.isNotEmpty) {
        AppNotifications.showSuccess(context, 'Fic saved to ${_displayPath(path)}');
      } else {
        AppNotifications.showInfo(context, 'Save cancelled.');
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context,
          message: 'Unable to save downloaded fic.',
        );
      }
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> onShare() async {
    final current = download.value;
    if (current == null || isWorking.value) return;
    isWorking.value = true;
    try {
      final name = current.fileName;
      final dir = Directory.systemTemp.createTempSync('ficshelf_');
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(current.bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: name));
      dir.deleteSync(recursive: true);
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context,
          message: 'Unable to share downloaded fic.',
        );
      }
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> onUploadToBookFusion() async {
    final current = download.value;
    final activeFic = fic;
    if (current == null || activeFic == null || isWorking.value) return;
    isWorking.value = true;
    try {
      AppNotifications.showInfo(context, 'Uploading to BookFusion...');

      Uint8List? coverBytes;
      try {
        coverBytes = await renderFicCoverPng(activeFic, dark: true);
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);
      }

      final result = await bookFusionService.uploadFic(
        current,
        activeFic,
        coverBytes: coverBytes,
        onProgress: (stage) {
          if (context.mounted) {
            AppNotifications.showInfo(context, stage);
          }
        },
      );

      if (!context.mounted) return;

      final uploadState = result.alreadyExisted ? 'Updated in' : 'Uploaded to';
      final coverState = result.coverUploaded ? '' : ' without cover';
      AppNotifications.showSuccess(context, '$uploadState BookFusion$coverState.');
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(
          e,
          stackTrace,
          context: context,
          message: 'Unable to upload to BookFusion.',
        );
      }
    } finally {
      isWorking.value = false;
    }
  }

  final onRetry = useCallback(() {
    attempt.value++;
  }, []);

  return (
    fic: fic,
    isDownloading: download.value == null && errorMessage.value == null,
    isWorking: isWorking.value,
    download: download.value,
    errorMessage: errorMessage.value,
    bookFusionEnabled: bookFusionEnabled,
    onSave: onSave,
    onShare: onShare,
    onUploadToBookFusion: onUploadToBookFusion,
    onRetry: onRetry,
  );
}
