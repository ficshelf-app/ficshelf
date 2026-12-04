import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' show Value;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef DetailsControllerState = ({
  Fic? fic,
  RefreshUpdate? unseenUpdate,
  bool isLoading,
  bool isPageReady,
  List<Shelf> shelves,
  bool canDownload,
  List<String> tags,
  List<String> pairings,
  VoidCallback onManageShelves,
  Future<void> Function(int rating) onRatingChanged,
  Future<void> Function(DateTime finishedAt) onFinishedDateChanged,
  Future<bool> Function(String review) onReviewSaved,
  void Function(String tag) onTagTapped,
  Future<void> Function(String url) onOpenSource,
  VoidCallback onEditFic,
  VoidCallback onDownload,
});

final _openUpdates = <String, Future<RefreshUpdate?>>{};

Future<RefreshUpdate?> _readUnseenUpdateOnce(String ficId) =>
    _openUpdates[ficId] ??= getIt<RefreshDao>().getUnseenUpdate(ficId);

DetailsControllerState useDetailsController({
  required String ficId,
  Fic? initialFic,
  VoidCallback? onDeleted,
}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final shelvesDao = getIt<ShelvesDao>();
  final errorReporter = getIt<ErrorReporter>();

  final ficSnapshot = useStream(
    useMemoized(() => db.queryFic(ficId).watchSingleOrNull(), [ficId]),
    initialData: initialFic,
  );
  useEffect(() {
    if (onDeleted == null) return null;
    if (ficSnapshot.connectionState == .active &&
        (ficSnapshot.data == null || ficSnapshot.data!.isDeleted)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) onDeleted();
      });
    }
    return null;
  }, [ficSnapshot.connectionState, ficSnapshot.data, onDeleted]);
  final unseenUpdate = useFuture(useMemoized(() => _readUnseenUpdateOnce(ficId), [ficId])).data;
  useEffect(
    () =>
        () => _openUpdates.remove(ficId),
    [ficId],
  );
  final shelvesSnapshot = useStream(
    useMemoized(() => shelvesDao.queryShelvesForFic(ficId).watch(), [ficId]),
  );

  final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;
  final isPageReady = ficSnapshot.hasData && shelvesSnapshot.hasData && !ficSnapshot.isLoading;
  useEffect(() {
    if (isPageReady) unawaited(getIt<RefreshDao>().clearUnseenUpdate(ficId));
    return null;
  }, [isPageReady, ficId]);
  final shelves = shelvesSnapshot.data ?? const <Shelf>[];
  final fic = ficSnapshot.data;
  final source = ficSnapshot.data?.source;
  final canDownload = !isLoading && source != null && source.isNotEmpty;
  final tags = useMemoized(() => fic?.tagList ?? const <String>[], [fic?.tags]);
  final pairings = useMemoized(() => fic?.pairingList ?? const <String>[], [fic?.pairings]);

  final onManageShelves = useCallback(() async {
    final currentShelfIds = shelves.map((s) => s.id).toList();
    final result = await showM3EModalBottomSheet<List<String>>(
      context: context,
      builder: (sheetContext) => ShelfSelectionSheet(
        initialSelectedShelfIds: currentShelfIds,
        onCreateShelf: ShelfEditSheet.show,
      ),
    );

    if (result != null) {
      await shelvesDao.setFicShelves(ficId, result);
    }
  }, [context, ficId, shelves]);

  final onRatingChanged = useCallback((int? rating) async {
    try {
      await db.updateRating(ficId, rating == 0 ? null : rating);
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: "Couldn't update rating. Try again",
      );
    }
  }, [context, db, ficId]);

  final onFinishedDateChanged = useCallback((DateTime finishedAt) async {
    try {
      await db.updateFinishedAt(ficId, finishedAt);
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: "Couldn't update finished date. Try again",
      );
    }
  }, [context, db, ficId]);

  final onReviewSaved = useCallback((String review) async {
    final trimmed = review.trim();
    try {
      await db.updateFic(
        FicsCompanion(id: Value(ficId), review: Value(trimmed.isEmpty ? null : trimmed)),
      );
      return true;
    } catch (e, stackTrace) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context.mounted ? context : null,
        message: "Couldn't save review. Try again",
      );
      return false;
    }
  }, [context, db, ficId]);

  final onTagTapped = useCallback((String tag) {
    context.router.navigate(LibraryRoute(q: tag));
  }, [context]);

  final onOpenSource = useCallback((String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        AppNotifications.showError(context, "Couldn't open link. Try again");
      }
    }
  }, [context]);

  final onEditFic = useCallback(() async {
    await context.router.push(EditRoute(ficId: ficId));
  }, [context, ficId]);

  final onDownload = useCallback(() async {
    final activeSource = source;
    if (activeSource == null) return;

    await context.router.push(DownloadRoute(ficId: ficId, source: activeSource));
  }, [context, ficId, source]);

  return (
    fic: fic,
    unseenUpdate: unseenUpdate,
    isLoading: isLoading,
    isPageReady: isPageReady,
    shelves: shelves,
    canDownload: canDownload,
    tags: tags,
    pairings: pairings,
    onManageShelves: onManageShelves,
    onRatingChanged: onRatingChanged,
    onFinishedDateChanged: onFinishedDateChanged,
    onReviewSaved: onReviewSaved,
    onTagTapped: onTagTapped,
    onOpenSource: onOpenSource,
    onEditFic: onEditFic,
    onDownload: onDownload,
  );
}
