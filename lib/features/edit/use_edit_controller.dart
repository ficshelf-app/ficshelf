import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/fetch_failure_message.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/edit/fetch_source_label.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/fetch_source_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef EditControllerState = ({
  FicFormController form,
  GlobalKey<FormState> formKey,
  bool isLoading,
  bool isSaving,
  bool isInitialLoadComplete,
  bool hasUnsavedChanges,
  String? fetchError,
  String? fetchedVia,
  VoidCallback onClose,
  Future<void> Function(String url) onLoadFromUrl,
  Future<void> Function(String url) onPickSourceAndFetch,
  Future<void> Function() onPasteAndFetch,
  VoidCallback onSave,
  VoidCallback onDelete,
});

EditControllerState useEditController({String? ficId, String? url}) {
  final context = useContext();
  final formKey = useMemoized(GlobalKey<FormState>.new);
  final form = useFicFormController();
  final db = getIt<FicsDao>();
  final ficHub = getIt<MetadataService>();
  final shelvesDao = getIt<ShelvesDao>();
  final errorReporter = getIt<ErrorReporter>();
  final settings = getIt<Settings>();

  final isLoading = useState(false);
  final isSaving = useState(false);
  final isInitialLoadComplete = useState(ficId == null && url == null);
  final hasUnsavedChanges = useState(false);
  final fetchError = useState<String?>(null);
  final fetchedVia = useState<String?>(null);

  useEffect(() {
    var lastUrl = form.sourceController.text;
    void clearOnEdit() {
      if (form.sourceController.text == lastUrl) return;
      lastUrl = form.sourceController.text;
      fetchError.value = null;
      fetchedVia.value = null;
    }

    form.sourceController.addListener(clearOnEdit);
    return () => form.sourceController.removeListener(clearOnEdit);
  }, []);

  useEffect(() {
    if (!isInitialLoadComplete.value) return null;
    void markDirty() => hasUnsavedChanges.value = true;
    form.changes.addListener(markDirty);
    return () => form.changes.removeListener(markDirty);
  }, [isInitialLoadComplete.value]);

  Future<void> saveFic() async {
    if (!formKey.currentState!.validate()) {
      AppNotifications.showError(context, 'Fix the highlighted fields to save.');
      return;
    }

    form.commitTagInput();
    isLoading.value = true;
    isSaving.value = true;
    try {
      final ficData = form.toCompanion();
      await db.saveFic(
        ficId == null ? ficData : ficData.copyWith(id: Value(ficId)),
        form.selectedShelfIds.value,
      );

      if (!context.mounted) return;
      AppNotifications.showSuccess(
        context,
        ficId == null ? 'Fic added successfully!' : 'Fic updated successfully!',
      );
      AppHaptics.confirm();
      context.router.pop();
    } catch (e, stackTrace) {
      errorReporter.handle(e, stackTrace, context: context);
    } finally {
      isLoading.value = false;
      isSaving.value = false;
    }
  }

  Future<bool> openExistingFic(String url) async {
    final existing = await db.findFicForUrl(url);
    if (existing == null || !context.mounted) return false;
    if (existing.isDeleted) {
      final restored = await runConfirmedAction(
        context,
        icon: M3EIcons.restore_from_trash_rounded,
        title: 'Restore from trash?',
        body: '"${existing.title}" by ${existing.author} is already in your trash.',
        confirmLabel: 'Restore',
        confirmIcon: M3EIcons.restore_from_trash_rounded,
        action: () => db.restoreFic(existing.id),
        successMessage: 'Fic restored',
        errorReporter: errorReporter,
      );
      if (!context.mounted) return true;
      if (!restored) {
        form.sourceController.text = url;
        return true;
      }
    } else {
      AppNotifications.showInfo(context, 'Already in your library');
    }
    unawaited(context.router.replace(EditRoute(ficId: existing.id)));
    return true;
  }

  Future<void> loadFieldsFromUrl(String url, {FicSource? only}) async {
    if (ficId == null && await openExistingFic(url)) return;
    fetchError.value = null;
    fetchedVia.value = null;
    isLoading.value = true;
    try {
      FicSource? source;
      final meta = await ficHub.fetchFicMetadata(
        Uri.parse(url),
        onSource: (s) => source = s,
        source: only,
      );
      form.applyMeta(meta);
      if (source case final s?) {
        fetchedVia.value = fetchSourceLabel(s, normalizeUrl(url).site);
      }
    } on UnsupportedUrlError catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
      fetchError.value =
          "This URL isn't supported yet. Currently supports AO3, FanFiction.net, and SIYE.";
    } on AuthRequiredError {
      fetchError.value = 'This AO3 work requires login. Add your session token in Settings.';
    } on StoryNotFoundError catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
      fetchError.value = 'Story not found. Check the URL and try again.';
    } on FetchError catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
      fetchError.value = fetchFailureMessage(e);
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
      fetchError.value = 'Error fetching fic metadata. Try entering details manually.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickSourceAndFetch(String url) async {
    final Site site;
    try {
      site = normalizeUrl(url).site;
    } on UnsupportedUrlError {
      return await loadFieldsFromUrl(url);
    }
    AppHaptics.select();
    final source = await showM3EModalBottomSheet<FicSource>(
      context: context,
      builder: (_) => FetchSourceSheet(
        site: site,
        sources: [
          if (site == Site.ffn && settings.hasFfnSession.value) FicSource.ffnApp,
          FicSource.direct,
          if (!kIsWeb) FicSource.proxy,
          if (settings.fichubEnabled.value) FicSource.fichub,
        ],
      ),
    );
    if (source == null || !context.mounted) return;
    await loadFieldsFromUrl(url, only: source);
  }

  Future<void> pasteAndFetch() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    final isLink = Uri.tryParse(text)?.hasAuthority == true && text.startsWith('http');
    if (!isLink) {
      if (context.mounted) AppNotifications.showError(context, 'No story link on your clipboard.');
      return;
    }
    form.sourceController.text = text;
    await loadFieldsFromUrl(text);
  }

  Future<void> initializeFields() async {
    if (ficId != null) {
      final fic = await db.queryFic(ficId).getSingleOrNull();

      if (fic == null) {
        if (!context.mounted) return;
        AppNotifications.showError(context, 'Fic not found');
        unawaited(context.router.maybePop());
        return;
      }

      final shelves = await shelvesDao.queryShelvesForFic(ficId).get();
      form.applyFic(fic, shelfIds: shelves.map((s) => s.id).toList(growable: false));
      isInitialLoadComplete.value = true;
      hasUnsavedChanges.value = false;
    } else if (url != null) {
      await loadFieldsFromUrl(url);
      isInitialLoadComplete.value = true;
    }
  }

  useEffect(() {
    initializeFields();
    return null;
  }, [url, ficId]);

  final onSave = useCallback(saveFic, [db, ficId, form, formKey]);

  final onLoadFromUrl = useCallback(loadFieldsFromUrl, [ficHub, form]);

  final onDelete = useCallback(() async {
    final didDelete = await runConfirmedAction(
      context,
      icon: M3EIcons.delete_outline_rounded,
      title: 'Delete Fic?',
      body:
          'Are you sure you want to delete "${form.titleController.text}" by ${form.authorController.text}?\n\nYou can restore it later from Trash.',
      confirmLabel: 'Move to Trash',
      confirmIcon: M3EIcons.delete_sweep_outlined,
      isDestructive: true,
      action: () => db.deleteFic(ficId!),
      successMessage: 'Fic deleted successfully!',
      errorMessage: 'Error deleting fic',
      errorReporter: errorReporter,
    );

    if (!didDelete || !context.mounted) return;
    context.router.popUntil(
      (route) => route.settings.name != EditRoute.name && route.settings.name != DetailsRoute.name,
    );
  }, [context, db, errorReporter, ficId, form]);

  final onClose = useCallback(() async {
    if (isSaving.value) return;
    AppHaptics.select();
    if (!context.mounted) return;
    if (!hasUnsavedChanges.value) {
      context.router.pop();
      return;
    }
    final discard = await confirmDiscard(
      context,
      body: "Your edits to this fic haven't been saved.",
    );
    if (discard && context.mounted) context.router.pop();
  }, [context, hasUnsavedChanges.value]);

  return (
    form: form,
    formKey: formKey,
    isLoading: isLoading.value,
    isSaving: isSaving.value,
    isInitialLoadComplete: isInitialLoadComplete.value,
    hasUnsavedChanges: hasUnsavedChanges.value,
    fetchError: fetchError.value,
    fetchedVia: fetchedVia.value,
    onClose: onClose,
    onLoadFromUrl: onLoadFromUrl,
    onPickSourceAndFetch: pickSourceAndFetch,
    onPasteAndFetch: pasteAndFetch,
    onSave: onSave,
    onDelete: onDelete,
  );
}
