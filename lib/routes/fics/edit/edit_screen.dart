import 'package:auto_route/auto_route.dart';
import 'dart:convert';

import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/book_turning_loader.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/fields/date_form_field.dart';
import 'package:ficshelf/components/fields/read_chapter_form_field.dart';
import 'package:ficshelf/components/fields/single_select_button.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/edit/components/tag_list_form_field.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    final ficHub = getIt<FicHubService>();
    final shelfService = getIt<ShelfService>();

    final isLoading = useState(false);

    final db = getIt<FicsDao>();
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
          await shelfService.setFicShelves(savedFicId, selectedShelfIds.value);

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
        titleController.text = meta.title;
        authorController.text = meta.author;
        chaptersController.text = meta.chapters?.toString() ?? "1";

        createdDate.value = meta.created;
        createdController.text = meta.created?.toIso8601String().substring(0, 10) ?? "";

        sourceController.text = meta.source;
        status.value = .fromValue(meta.status);
        descriptionController.text =
            meta.description?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), "") ?? "";

        updatedDate.value = meta.updated;
        updatedController.text = meta.updated?.toIso8601String().substring(0, 10) ?? "";

        tags.value = meta.tags;

        wordsController.text = wordsFormatter.format(meta.words);
      } catch (e, stackTrace) {
        // Log the error but provide a manual fallback for the user
        errorReporter.log(e, stackTrace);

        if (context.mounted) {
          AppNotifications.showError(
            context,
            'Error fetching fic metadata',
            action: SnackBarAction(
              label: 'Enter Manually',
              textColor: Colors.white,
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
        final fic = await db.getFic(ficId!).getSingleOrNull();

        if (fic == null) {
          if (!context.mounted) return;
          AppNotifications.showError(context, 'Fic not found');
          context.router.maybePop();
          return;
        }

        titleController.text = fic.title;
        authorController.text = fic.author;
        chaptersController.text = fic.chapters?.toString() ?? "1";

        createdDate.value = fic.createdAt;
        createdController.text = fic.createdAt?.toIso8601String().substring(0, 10) ?? "";

        sourceController.text = fic.source ?? "";
        status.value = fic.status;
        descriptionController.text =
            fic.description?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), "") ?? "";

        updatedDate.value = fic.updatedAt;
        updatedController.text = fic.updatedAt?.toIso8601String().substring(0, 10) ?? "";

        tags.value = (jsonDecode(fic.tags) as List<dynamic>).cast<String>();

        wordsController.text = wordsFormatter.format(fic.words);
        selectedReadState.value = fic.readStatus;
        finishedDate.value = fic.finishedAt ?? .now();
        rating.value = fic.rating ?? 0;
        reviewController.text = fic.review ?? "";
        readChapter.value = fic.readChapter ?? 0;

        final shelves = await shelfService.getShelvesForFic(ficId!).get();
        selectedShelfIds.value = shelves.map((s) => s.id).toList();
      } else if (url != null) {
        loadFieldsFromUrl(url!);
      }
    }

    useEffect(() {
      initializeFields();
      return null;
    }, [url, ficId]);

    return Scaffold(
      appBar: AppBar(
        title: Text(ficId != null ? "Edit Fic" : "Add Fic"),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.router.maybePop(),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              SingleChildScrollView(
                padding: const .only(bottom: 16),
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
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Details",
                            subtitle: "Basic information about the fic",
                          ),
                          child: Padding(
                            padding: const .symmetric(horizontal: 12),
                            child: Column(
                              spacing: 6,
                              children: [
                                ClearableTextFormField(
                                  controller: titleController,
                                  labelText: 'Title',
                                  helperText: 'e.g., The Adventures of Sherlock Holmes',
                                  required: true,
                                  validator: (value) =>
                                      value!.isEmpty ? 'Please enter a title' : null,
                                ),
                                ClearableTextFormField(
                                  controller: authorController,
                                  labelText: 'Author',
                                  helperText: 'e.g., Arthur Conan Doyle',
                                  required: true,
                                  validator: (value) =>
                                      value!.isEmpty ? 'Please enter an author' : null,
                                ),
                                ClearableTextFormField(
                                  controller: descriptionController,
                                  labelText: 'Description',
                                  helperText: 'A brief summary of the fanfiction',
                                  maxLines: 5,
                                ),
                                Row(
                                  spacing: 6,
                                  children: [
                                    ClearableTextFormField(
                                      controller: wordsController,
                                      focusNode: wordsFocusNode,
                                      labelText: 'Words',
                                      required: true,
                                      helperText: 'Number of words in the fic',
                                      keyboardType: .number,
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Required';
                                        }
                                        final plainValue = value.replaceAll(',', '');
                                        if (int.tryParse(plainValue) == null) {
                                          return 'Invalid number';
                                        }
                                        return null;
                                      },
                                    ).expanded(flex: 6),
                                    ClearableTextFormField(
                                      controller: chaptersController,
                                      labelText: 'Chapters',
                                      helperText: 'Number of chapters',
                                      keyboardType: .number,
                                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                      validator: (value) {
                                        if (value != null && value.isNotEmpty) {
                                          if (int.tryParse(value) == null) {
                                            return 'Invalid number';
                                          }
                                        }
                                        return null;
                                      },
                                    ).expanded(flex: 4),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Reading Progress",
                            subtitle: "Track your position",
                          ),
                          child: Padding(
                            padding: const .symmetric(horizontal: 12),
                            child: Column(
                              spacing: 12,
                              children: [
                                SingleSelectButton(
                                  label: 'Reading Status',
                                  showLabel: false,
                                  selected: selectedReadState.value.value,
                                  options: {
                                    ReadStatus.unread.value: ReadStatus.unread.label,
                                    ReadStatus.reading.value: ReadStatus.reading.label,
                                    ReadStatus.finished.value: ReadStatus.finished.label,
                                  },
                                  hiddenOptions: {
                                    ReadStatus.abandoned.value: ReadStatus.abandoned.label,
                                  },
                                  onChanged: (value) =>
                                      selectedReadState.value = .fromValue(value!),
                                ),
                                if (selectedReadState.value == .reading ||
                                    selectedReadState.value == .abandoned)
                                  ReadChapterFormField(
                                    value: readChapter.value,
                                    maxValue: chaptersController.text.isNotEmpty
                                        ? int.parse(chaptersController.text)
                                        : -1 >>> 1,
                                    onChanged: (value) => readChapter.value = value,
                                  ),
                                if (selectedReadState.value == .finished)
                                  DateFormField(
                                    initialDate: finishedDate.value,
                                    onDateSelected: (updated) => finishedDate.value = updated,
                                  ),
                              ],
                            ),
                          ),
                        ).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Organization",
                            subtitle: "Categorize your fics",
                          ),
                          child: Padding(
                            padding: const .symmetric(horizontal: 12),
                            child: Column(
                              spacing: 12,
                              children: [
                                StreamBuilder<List<Shelf>>(
                                  stream: shelfService.watchShelves().watch(),
                                  builder: (context, snapshot) {
                                    final allShelves = snapshot.data ?? [];
                                    final selectedShelves = allShelves
                                        .where((s) => selectedShelfIds.value.contains(s.id))
                                        .toList();

                                    return CustomInputWrapper(
                                      child: ListTile(
                                        onTap: () async {
                                          final result = await showModalBottomSheet<List<String>>(
                                            context: context,
                                            isScrollControlled: true,
                                            builder: (context) => ShelfSelectionSheet(
                                              initialSelectedShelfIds: selectedShelfIds.value,
                                            ),
                                          );
                                          if (result != null) {
                                            selectedShelfIds.value = result;
                                          }
                                        },
                                        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                                        // tileColor: context.surfaceContainerHighest.withValues(
                                        //   alpha: 0.3,
                                        // ),
                                        contentPadding: const .symmetric(horizontal: 12),
                                        leading: const Icon(Icons.shelves),
                                        title: Text(
                                          'Shelves',
                                          style: context.bodyLarge?.copyWith(
                                            color: context.onSurfaceVariant,
                                          ),
                                        ),
                                        subtitle: selectedShelves.isEmpty
                                            ? null
                                            : Padding(
                                                padding: const .only(top: 6),
                                                child: Wrap(
                                                  spacing: 4,
                                                  runSpacing: 4,
                                                  children: selectedShelves.map((s) {
                                                    final color = ShelfColors.parseColor(s.color);
                                                    return Container(
                                                      padding: const .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            color?.withValues(alpha: 0.1) ??
                                                            context.surfaceContainerHighest,
                                                        borderRadius: .circular(4),
                                                        border: Border.all(
                                                          color:
                                                              color?.withValues(alpha: 0.3) ??
                                                              context.outline.withValues(
                                                                alpha: 0.3,
                                                              ),
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: .min,
                                                        children: [
                                                          Icon(
                                                            ShelfIcons.getIcon(s.icon),
                                                            size: 12,
                                                            color: color,
                                                          ),
                                                          const SizedBox(width: 4),
                                                          Text(
                                                            s.name,
                                                            style: const TextStyle(fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  }).toList(),
                                                ),
                                              ),
                                        trailing: const Icon(Icons.arrow_drop_down_rounded),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Review",
                            subtitle: "Your personal thoughts",
                          ),
                          child: Padding(
                            padding: const .symmetric(horizontal: 12),
                            child: Column(
                              spacing: 12,
                              children: [
                                StarRatingFormField(
                                  value: rating.value,
                                  onChanged: (v) => rating.value = v,
                                  size: 40,
                                ).toCenter(),
                                ClearableTextFormField(
                                  controller: reviewController,
                                  labelText: 'Review',
                                  helperText: 'Your thoughts on this fic',
                                  maxLines: 5,
                                ),
                              ],
                            ),
                          ),
                        ).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Content & Source",
                            subtitle: "URL, stats, and metadata",
                          ),
                          child: Padding(
                            padding: const .symmetric(horizontal: 12),
                            child: Column(
                              spacing: 12,
                              children: [
                                ClearableTextFormField(
                                  controller: sourceController,
                                  labelText: 'Source URL',
                                  helperText: 'e.g., https://archiveofourown.org/works/...',
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return null;
                                    if (!value.startsWith('http://') &&
                                        !value.startsWith('https://')) {
                                      return 'URL must start with http:// or https://';
                                    }
                                    final uri = Uri.tryParse(value);
                                    if (uri == null || !uri.hasAbsolutePath) {
                                      return 'Please enter a valid URL';
                                    }
                                    return null;
                                  },
                                ),
                                SingleSelectButton(
                                  label: 'Fic Status',
                                  showLabel: false,
                                  selected: status.value.value,
                                  options: {
                                    FicStatus.ongoing.value: FicStatus.ongoing.label,
                                    FicStatus.complete.value: FicStatus.complete.label,
                                  },
                                  onChanged: (value) => status.value = .fromValue(value!),
                                ).paddingOnly(bottom: 12),
                                Row(
                                  spacing: 12,
                                  children: [
                                    ClearableTextFormField(
                                      controller: createdController,
                                      labelText: 'Created',
                                      readOnly: true,
                                      onClear: () => createdDate.value = null,
                                      onTap: () async {
                                        DateTime? pickedDate = await showDatePicker(
                                          context: context,
                                          initialDate: createdDate.value ?? DateTime.now().toUtc(),
                                          firstDate: DateTime(1970),
                                          lastDate: DateTime.now().toUtc(),
                                        );
                                        if (pickedDate != null) {
                                          pickedDate = pickedDate.toUtc();
                                          createdDate.value = pickedDate;
                                          createdController.text = pickedDate
                                              .toIso8601String()
                                              .substring(0, 10);
                                        }
                                      },
                                    ).expanded(),
                                    ClearableTextFormField(
                                      controller: updatedController,
                                      labelText: 'Updated',
                                      readOnly: true,
                                      onClear: () => updatedDate.value = null,
                                      onTap: () async {
                                        DateTime? pickedDate = await showDatePicker(
                                          context: context,
                                          initialDate: updatedDate.value ?? DateTime.now().toUtc(),
                                          firstDate: DateTime(1970),
                                          lastDate: DateTime.now().toUtc(),
                                        );
                                        if (pickedDate != null) {
                                          pickedDate = pickedDate.toUtc();
                                          updatedDate.value = pickedDate;
                                          updatedController.text = pickedDate
                                              .toIso8601String()
                                              .substring(0, 10);
                                        }
                                      },
                                    ).expanded(),
                                  ],
                                ),
                                TagListFormField(
                                  initialTags: tags.value,
                                  onChanged: (value) => tags.value = value,
                                  helperText: 'e.g., Angst, F/M, Ship, etc.',
                                  labelText: 'Tags',
                                ),
                              ],
                            ),
                          ),
                        ).paddingOnly(bottom: 16),
                        if (ficId != null)
                          AppSection(
                            header: const AppSectionHeader(
                              title: "Danger Zone",
                              subtitle: "Destructive actions",
                            ),
                            child: Padding(
                              padding: const .symmetric(horizontal: 12),
                              child: Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: .circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: context.error.withValues(alpha: 0.3),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: FilledButton.icon(
                                      onPressed: () async {
                                        final bool confirmDelete =
                                            await showDialog<bool>(
                                              context: context,
                                              builder: (context) => CustomDialog(
                                                icon: Icons.delete_outline_rounded,
                                                title: 'Delete Fic?',
                                                body:
                                                    'Are you sure you want to delete "${titleController.text}" by ${authorController.text}?\n\nYou can restore it later from Settings > Deleted Fics.',
                                                primaryActionLabel: 'Move to Trash',
                                                primaryActionIcon: Icons.delete_sweep_outlined,
                                                onPrimaryAction: () => Navigator.pop(context, true),
                                                onSecondaryAction: () =>
                                                    Navigator.pop(context, false),
                                                isDestructive: true,
                                              ),
                                            ) ??
                                            false;

                                        if (confirmDelete) {
                                          try {
                                            await db.deleteFic(ficId!);
                                            if (!context.mounted) return;
                                            AppNotifications.showSuccess(
                                              context,
                                              'Fic deleted successfully!',
                                            );

                                            context.router.popUntil(
                                              (route) =>
                                                  route.settings.name != EditRoute.name &&
                                                  route.settings.name != DetailsRoute.name,
                                            );
                                          } catch (e, stackTrace) {
                                            if (context.mounted) {
                                              errorReporter.handle(
                                                e,
                                                stackTrace,
                                                context: context,
                                                message: "Error deleting fic",
                                              );
                                            }
                                          }
                                        }
                                      },
                                      icon: const Icon(Icons.delete_outline),
                                      label: const Text("Delete Fic"),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: context.error,
                                        foregroundColor: context.onError,
                                        padding: const .all(16),
                                        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ).paddingOnly(bottom: 16),
                      ],
                    ),
                  ).paddingOnly(bottom: 72),
                ),
              ).expanded(),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const .all(24.0),
              child: FloatingDock(
                children: [
                  if (sourceController.text.isNotEmpty)
                    FloatingDockButton(
                      label: 'Refresh from Source',
                      icon: Icons.refresh_rounded,
                      onPressed: () => loadFieldsFromUrl(sourceController.text),
                      color: context.tertiary,
                    ),
                  FloatingDockButton(
                    label: 'Save',
                    icon: Icons.save_rounded,
                    onPressed: isLoading.value ? null : saveFic,
                  ),
                ],
              ),
            ),
          ),
          if (isLoading.value) ...[
            const Opacity(
              opacity: 0.66,
              child: ModalBarrier(dismissible: false, color: Colors.black),
            ),
            const Center(
              child: Column(
                mainAxisSize: .min,
                children: [
                  BookTurningLoader(width: 160, height: 120),
                  SizedBox(height: 16),
                  Text(
                    'Loading details...',
                    style: TextStyle(color: Colors.white, fontWeight: .w500),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

@RoutePage()
class AddScreen extends EditScreen {
  const AddScreen({super.key, @QueryParam() super.url}) : super(ficId: null);
}
