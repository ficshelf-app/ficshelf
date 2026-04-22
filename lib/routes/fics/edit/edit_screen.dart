import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/router.gr.dart';
import 'dart:convert';

import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/book_turning_loader.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_details_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_progress_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_metadata_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_review_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_source_section.dart';
import 'package:ficshelf/routes/fics/edit/models/fic_draft.dart';
import 'package:ficshelf/components/fields/shelf_selection_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/run_confirmed_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

@RoutePage()
class EditScreen extends HookWidget {
  final String? url;
  final String? ficId;

  const EditScreen({super.key, @QueryParam() this.url, @PathParam() this.ficId});

  @override
  Widget build(BuildContext context) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final titleController = useTextEditingController();
    final authorController = useTextEditingController();
    final chaptersController = useTextEditingController();
    final createdController = useTextEditingController();
    final sourceController = useTextEditingController();

    final descriptionController = useTextEditingController();
    final updatedController = useTextEditingController();
    final wordsController = useTextEditingController();
    final wordsFocusNode = useFocusNode();
    final sourceValue = useValueListenable(sourceController);

    final wordsFormatter = useMemoized(() => NumberFormat.decimalPattern());

    useEffect(() {
      void formatWords() {
        if (!wordsFocusNode.hasFocus) {
          final val = int.tryParse(wordsController.text.replaceAll(',', ''));
          if (val != null) {
            wordsController.text = wordsFormatter.format(val);
          }
        } else {
          wordsController.text = wordsController.text.replaceAll(',', '');
        }
      }

      wordsFocusNode.addListener(formatWords);
      return () => wordsFocusNode.removeListener(formatWords);
    }, [wordsFocusNode]);
    final reviewController = useTextEditingController();

    final createdDate = useState<DateTime?>(null);
    final updatedDate = useState<DateTime?>(null);
    final finishedDate = useState<DateTime?>(DateTime.now().toUtc());
    final status = useState(FicStatus.complete);
    final selectedReadState = useState(ReadStatus.unread);
    final rating = useState<int>(0);
    final tags = useState<List<String>>(const []);
    final selectedShelfIds = useState<List<String>>(const []);
    final readChapter = useState<int>(0);
    final ficHub = getIt<MetadataService>();
    final shelvesDao = getIt<ShelvesDao>();

    final isLoading = useState(false);
    final hasSource = sourceValue.text.isNotEmpty;
    final isInitialLoadComplete = useState(ficId == null && url == null);

    final db = getIt<FicsDao>();
    final haptics = getIt<HapticsService>();
    final errorReporter = getIt<ErrorReporter>();

    String? nullIfEmpty(String? value) => value == null || value.isEmpty ? null : value;

    Future<void> saveFic() async {
      if (formKey.currentState!.validate()) {
        isLoading.value = true;

        try {
          final ficData = FicsCompanion(
            title: Value(titleController.text),
            author: Value(authorController.text),
            words: Value(int.tryParse(wordsController.text.replaceAll(',', ''))!),
            source: Value(nullIfEmpty(sourceController.text)),
            description: Value(nullIfEmpty(descriptionController.text)),
            chapters: Value(int.tryParse(chaptersController.text) ?? 1),
            status: Value(FicStatus.fromValue(status.value.value)),
            readStatus: Value(ReadStatus.fromValue(selectedReadState.value.value)),
            rating: Value(rating.value > 0 ? rating.value : null),
            review: Value(nullIfEmpty(reviewController.text)),
            createdAt: Value(createdDate.value),
            updatedAt: Value(updatedDate.value),
            finishedAt: Value(
              selectedReadState.value == .finished && finishedDate.value != null
                  ? finishedDate.value!
                  : null,
            ),
            readChapter: Value(selectedReadState.value == .reading ? readChapter.value : null),
            tags: Value(jsonEncode(tags.value)),
          );

          final String savedFicId;
          if (ficId != null) {
            await db.updateFic(ficData.copyWith(id: Value(ficId!)));
            savedFicId = ficId!;

            if (!context.mounted) return;
            AppNotifications.showSuccess(context, 'Fic updated successfully!');
          } else {
            final fic = await db.createFic(ficData);
            savedFicId = fic.id;

            if (!context.mounted) return;
            AppNotifications.showSuccess(context, 'Fic added successfully!');
          }

          // Save shelf assignments
          await shelvesDao.setFicShelves(savedFicId, selectedShelfIds.value);
          await haptics.medium();

          if (!context.mounted) return;

          context.router.maybePop();
        } catch (e, stackTrace) {
          if (context.mounted) {
            errorReporter.handle(e, stackTrace, context: context, message: 'Error saving fic');
          }
        } finally {
          isLoading.value = false;
        }
      }
    }

    Future<void> loadFieldsFromUrl(String url) async {
      isLoading.value = true;
      try {
        final meta = await ficHub.fetchFicMetadata(.parse(url));
        final draft = FicDraft.fromMeta(
          meta,
          readStatus: selectedReadState.value,
          finishedDate: finishedDate.value,
          rating: rating.value,
          review: reviewController.text,
          readChapter: readChapter.value,
          selectedShelfIds: selectedShelfIds.value,
        );
        draft.applyToControllers(
          titleController: titleController,
          authorController: authorController,
          chaptersController: chaptersController,
          createdController: createdController,
          sourceController: sourceController,
          descriptionController: descriptionController,
          updatedController: updatedController,
          wordsController: wordsController,
          reviewController: reviewController,
          createdDateState: createdDate,
          updatedDateState: updatedDate,
          finishedDateState: finishedDate,
          statusState: status,
          readStatusState: selectedReadState,
          ratingState: rating,
          tagsState: tags,
          readChapterState: readChapter,
          selectedShelfIdsState: selectedShelfIds,
          wordsFormatter: wordsFormatter,
        );
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);

        if (context.mounted) {
          AppNotifications.showError(
            context,
            'Error fetching fic metadata',
            secondaryAction: AppNotificationAction(
              label: 'Enter Manually',
              onPressed: () {
                if (context.mounted) {
                  sourceController.text = url;
                }
              },
            ),
          );
        }
      } finally {
        isLoading.value = false;
      }
    }

    void initializeFields() async {
      if (ficId != null) {
        final fic = await db.queryFic(ficId!).getSingleOrNull();

        if (fic == null) {
          if (!context.mounted) return;
          AppNotifications.showError(context, 'Fic not found');
          context.router.maybePop();
          return;
        }

        final shelves = await shelvesDao.queryShelvesForFic(ficId!).get();
        final draft = FicDraft.fromFic(
          fic,
          selectedShelfIds: shelves.map((s) => s.id).toList(growable: false),
        );
        draft.applyToControllers(
          titleController: titleController,
          authorController: authorController,
          chaptersController: chaptersController,
          createdController: createdController,
          sourceController: sourceController,
          descriptionController: descriptionController,
          updatedController: updatedController,
          wordsController: wordsController,
          reviewController: reviewController,
          createdDateState: createdDate,
          updatedDateState: updatedDate,
          finishedDateState: finishedDate,
          statusState: status,
          readStatusState: selectedReadState,
          ratingState: rating,
          tagsState: tags,
          readChapterState: readChapter,
          selectedShelfIdsState: selectedShelfIds,
          wordsFormatter: wordsFormatter,
        );
        isInitialLoadComplete.value = true;
      } else if (url != null) {
        await loadFieldsFromUrl(url!);
        isInitialLoadComplete.value = true;
      }
    }

    useEffect(() {
      initializeFields();
      return null;
    }, [url, ficId]);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(ficId != null ? "Edit Fic" : "Add Fic"),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () async {
            await haptics.selection();
            if (context.mounted) {
              context.router.maybePop();
            }
          },
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              SingleChildScrollView(
                padding: .only(bottom: MediaQuery.paddingOf(context).bottom + 76),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: AnimateList(
                      interval: 50.ms,
                      effects: [
                        const FadeEffect(duration: Duration(milliseconds: 400)),
                        const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
                      ],
                      children: [
                        EditSourceSection(
                          sourceController: sourceController,
                        ).paddingOnly(bottom: 16),
                        Row(
                          spacing: 12,
                          children: [
                            const Divider().expanded(),
                            Text('Manual Editing', style: Theme.of(context).textTheme.labelMedium),
                            const Divider().expanded(),
                          ],
                        ).paddingSymmetric(horizontal: 12).paddingOnly(bottom: 16),
                        EditDetailsSection(
                          titleController: titleController,
                          authorController: authorController,
                          descriptionController: descriptionController,
                          wordsController: wordsController,
                          chaptersController: chaptersController,
                          wordsFocusNode: wordsFocusNode,
                        ).paddingOnly(bottom: 16),
                        EditProgressSection(
                          selectedReadState: selectedReadState,
                          readChapter: readChapter,
                          finishedDate: finishedDate,
                          maxChapters: chaptersController.text.isNotEmpty
                              ? int.tryParse(chaptersController.text) ?? -1 >>> 1
                              : -1 >>> 1,
                        ).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Organization",
                            subtitle: "Categorize your fics",
                          ),
                          child: Column(
                            spacing: 12,
                            children: [
                              ShelfSelectionFormField(
                                initialSelectedShelfIds: selectedShelfIds.value,
                                onChanged: (value) => selectedShelfIds.value = value,
                              ),
                            ],
                          ).paddingSymmetric(horizontal: 12),
                        ).paddingOnly(bottom: 16),
                        EditReviewSection(
                          rating: rating,
                          reviewController: reviewController,
                        ).paddingOnly(bottom: 16),
                        EditMetadataSection(
                          status: status,
                          createdController: createdController,
                          createdDate: createdDate,
                          updatedController: updatedController,
                          updatedDate: updatedDate,
                          tags: tags,
                        ),
                      ],
                    ),
                  ),
                ),
              ).expanded(),
            ],
          ),
          if (isLoading.value) ...[
            const Opacity(
              opacity: 0.66,
              child: ModalBarrier(dismissible: false, color: Colors.black),
            ),
            const Column(
              mainAxisSize: .min,
              children: [
                BookTurningLoader(width: 160, height: 120),
                SizedBox(height: 16),
                Text(
                  'Loading details...',
                  style: TextStyle(color: Colors.white, fontWeight: .w500),
                ),
              ],
            ).toCenter(),
          ],
        ],
      ),
      bottomNavigationBar: AnimatedStickyActionBar(
        visible: isInitialLoadComplete.value,
        actions: [
          if (hasSource)
            StickyActionBarAction(
              label: 'Refresh from Source',
              icon: Icons.refresh_rounded,
              onPressed: isLoading.value ? null : () => loadFieldsFromUrl(sourceValue.text),
              variant: .tonal,
              flex: 4,
            ),
          StickyActionBarAction(
            label: 'Save',
            icon: Icons.save_rounded,
            onPressed: isLoading.value ? null : saveFic,
            flex: 2,
          ),
          if (ficId != null)
            StickyActionBarAction(
              icon: Icons.delete_rounded,
              onPressed: isLoading.value
                  ? null
                  : () async {
                      final didDelete = await runConfirmedAction(
                        context,
                        icon: Icons.delete_outline_rounded,
                        title: 'Delete Fic?',
                        body:
                            'Are you sure you want to delete "${titleController.text}" by ${authorController.text}?\n\nYou can restore it later from Settings > Deleted Fics.',
                        confirmLabel: 'Move to Trash',
                        confirmIcon: Icons.delete_sweep_outlined,
                        isDestructive: true,
                        action: () => db.deleteFic(ficId!),
                        successMessage: 'Fic deleted successfully!',
                        errorMessage: 'Error deleting fic',
                        errorReporter: errorReporter,
                      );

                      if (!didDelete || !context.mounted) return;
                      context.router.popUntil(
                        (route) =>
                            route.settings.name != EditRoute.name &&
                            route.settings.name != DetailsRoute.name,
                      );
                    },
              variant: .destructive,
              flex: 1,
            ),
        ],
      ),
    );
  }
}

@RoutePage()
class AddScreen extends EditScreen {
  const AddScreen({super.key, @QueryParam() super.url}) : super(ficId: null);
}
