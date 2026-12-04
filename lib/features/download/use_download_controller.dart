import 'dart:typed_data';

import 'package:ficfetch/ficfetch.dart' show FicSource;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/edit/fetch_source_label.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

typedef DownloadControllerState = ({
  Fic? fic,
  bool isWorking,
  DownloadedFic? download,
  String? errorMessage,
  bool bookFusionEnabled,
  String? bookFusionStage,
  Future<void> Function() onSave,
  Future<void> Function() onShare,
  Future<void> Function() onUploadToBookFusion,
  VoidCallback onRetry,
});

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
  final bookFusionStage = useState<String?>(null);
  final attempt = useState(0);

  useEffect(() {
    var cancelled = false;
    download.value = null;
    errorMessage.value = null;

    () async {
      try {
        final fic = await db.queryFic(ficId).getSingleOrNull();
        final cover = fic == null ? null : await renderFicCoverPng(fic, width: 800, height: 1200);
        FicSource? fetchedFrom;
        final result = await ficHub.downloadFic(
          Uri.parse(source),
          coverImage: cover,
          onSource: (s) => fetchedFrom = s,
        );
        if (cancelled) return;
        download.value = result;
        if (fetchedFrom case final s? when context.mounted) {
          AppNotifications.showInfo(context, 'Downloaded from ${fetchedFromLabel(s)}');
        }
      } catch (e, stackTrace) {
        if (cancelled) return;
        errorReporter.log(e, stackTrace);
        errorMessage.value = userMessage(e);
      }
    }();

    return () {
      cancelled = true;
    };
  }, [source, attempt.value]);

  Future<void> runWorking(String errorMessage, Future<void> Function() work) async {
    isWorking.value = true;
    try {
      await work();
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: errorMessage,
      );
    } finally {
      if (context.mounted) isWorking.value = false;
    }
  }

  Future<void> onSave() async {
    final current = download.value;
    if (current == null || isWorking.value) return;
    await runWorking("Couldn't save the fic. Try again", () async {
      final path = await ficHub.saveDownloadedFic(current);

      if (!context.mounted) return;

      if (path != null && path.isNotEmpty) {
        final location = savedLocation(path, current.fileName);
        AppNotifications.showSuccess(context, 'Fic saved to $location');
      } else {
        AppNotifications.showInfo(context, 'Save cancelled');
      }
    });
  }

  Future<void> onShare() async {
    final current = download.value;
    if (current == null || isWorking.value) return;
    await runWorking("Couldn't share the fic. Try again", () async {
      final name = current.fileName;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(current.bytes, mimeType: 'application/epub+zip')],
          fileNameOverrides: [name],
          subject: name,
        ),
      );
    });
  }

  Future<void> onUploadToBookFusion() async {
    final current = download.value;
    final activeFic = fic;
    if (current == null || activeFic == null || isWorking.value) return;
    await runWorking("Couldn't upload to BookFusion. Try again", () async {
      bookFusionStage.value = 'Preparing...';
      try {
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
            if (context.mounted) bookFusionStage.value = stage;
          },
        );

        if (!context.mounted) return;

        final uploadState = result.alreadyExisted ? 'Updated in' : 'Uploaded to';
        final coverState = result.coverUploaded ? '' : ' without cover';
        AppNotifications.showSuccess(context, '$uploadState BookFusion$coverState');
      } finally {
        if (context.mounted) bookFusionStage.value = null;
      }
    });
  }

  final onRetry = useCallback(() {
    attempt.value++;
  }, []);

  return (
    fic: fic,
    isWorking: isWorking.value,
    download: download.value,
    errorMessage: errorMessage.value,
    bookFusionEnabled: bookFusionEnabled,
    bookFusionStage: bookFusionStage.value,
    onSave: onSave,
    onShare: onShare,
    onUploadToBookFusion: onUploadToBookFusion,
    onRetry: onRetry,
  );
}
