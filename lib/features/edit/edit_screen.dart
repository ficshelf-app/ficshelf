import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/core/widgets/floating_toolbar.dart';
import 'package:ficshelf/core/widgets/reading_column.dart';
import 'package:ficshelf/features/edit/use_edit_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_details_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_metadata_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_progress_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_review_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_source_section.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class EditScreen extends HookWidget {
  const new({super.key, @QueryParam() this.url, @PathParam() this.ficId});
  final String? url;
  final String? ficId;

  @override
  Widget build(BuildContext context) {
    final controller = useEditController(ficId: ficId, url: url);
    final form = controller.form;
    final wide = isWide(context);
    final scheme = M3ETheme.of(context).colorScheme;

    final sourceSection = IgnorePointer(
      ignoring: controller.isLoading,
      child: EditSourceSection(
        form: form,
        isLoading: controller.isLoading,
        fetchError: controller.fetchError,
        fetchedVia: controller.fetchedVia,
        onFetch: controller.onLoadFromUrl,
        onPickSourceAndFetch: controller.onPickSourceAndFetch,
        onPasteAndFetch: ficId == null ? controller.onPasteAndFetch : null,
      ),
    );
    final detailsSection = IgnorePointer(
      ignoring: controller.isLoading,
      child: EditDetailsSection(form: form),
    );
    final progressSection = EditProgressSection(form: form);
    final shelvesSection = AppSection.titled(
      title: 'Shelves',
      child: ShelfSelectionFormField(
        labelText: 'Add to shelves',
        initialSelectedShelfIds: form.selectedShelfIds.value,
        onChanged: (value) => form.selectedShelfIds.value = value,
        onCreateShelf: ShelfEditSheet.show,
      ),
    );
    final reviewSection = EditReviewSection(form: form);
    final metadataSection = IgnorePointer(
      ignoring: controller.isLoading,
      child: EditMetadataSection(form: form),
    );

    return PopScope(
      canPop: !controller.hasUnsavedChanges && !controller.isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.onClose();
      },
      child: Scaffold(
        extendBody: !wide,
        appBar: M3EAppBar.top(
          title: Text(ficId != null ? 'Edit fic' : 'Add fic'),
          leading: M3EIconButton(
            icon: const Icon(M3EIcons.close),
            tooltip: 'Close',
            onPressed: controller.isSaving ? null : controller.onClose,
            variant: .standard,
          ),
          actions: wide
              ? [
                  if (ficId == null)
                    M3EButton.tonal(
                      size: M3EButtonSize.xs,
                      icon: const Icon(M3EIcons.content_paste),
                      label: const Text('Paste'),
                      onPressed: controller.isLoading ? null : controller.onPasteAndFetch,
                    ),
                  if (ficId != null)
                    M3EIconButton(
                      icon: Icon(M3EIcons.delete_rounded, color: scheme.error),
                      tooltip: 'Delete fic',
                      onPressed: controller.isLoading ? null : controller.onDelete,
                      variant: .standard,
                    ),
                  const SizedBox(width: AppSpacing.xs),
                  M3EButton.filled(
                    size: M3EButtonSize.xs,
                    icon: BusyIcon(
                      busy: controller.isSaving,
                      color: scheme.onPrimary,
                      icon: const Icon(M3EIcons.save_rounded),
                    ),
                    label: const Text('Save'),
                    onPressed: controller.isLoading ? null : controller.onSave,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ]
              : null,
        ),
        body: Form(
          key: controller.formKey,
          child: SingleChildScrollView(
            padding: .only(
              top: AppSpacing.sm,
              bottom: wide ? AppSpacing.xxl : AppChrome.toolbarScrollClearance(context),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 900) {
                  return Align(
                    alignment: .topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Padding(
                        padding: const .symmetric(horizontal: AppSpacing.lg),
                        child: Row(
                          crossAxisAlignment: .start,
                          spacing: AppSpacing.xl,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  sourceSection,
                                  const M3EDivider(
                                    indent: AppSpacing.lg,
                                    endIndent: AppSpacing.lg,
                                  ).paddingSymmetric(vertical: AppSpacing.lg),
                                  detailsSection,
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: .stretch,
                                spacing: AppSpacing.lg,
                                children: [
                                  progressSection,
                                  shelvesSection,
                                  reviewSection,
                                  metadataSection,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ReadingColumn(
                  maxWidth: 640,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: AnimateList(
                      interval: 50.ms,
                      effects: [
                        const FadeEffect(duration: Duration(milliseconds: 400)),
                        const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
                      ],
                      children: [
                        sourceSection,
                        const M3EDivider(
                          indent: AppSpacing.lg,
                          endIndent: AppSpacing.lg,
                        ).paddingSymmetric(vertical: AppSpacing.lg),
                        detailsSection.paddingOnly(bottom: AppSpacing.lg),
                        progressSection.paddingOnly(bottom: AppSpacing.lg),
                        shelvesSection.paddingOnly(bottom: AppSpacing.lg),
                        reviewSection.paddingOnly(bottom: AppSpacing.lg),
                        metadataSection,
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : FloatingToolbar(
                isReady: controller.isInitialLoadComplete,
                actions: [
                  M3EToolbarAction(
                    icon: M3EIcons.save_rounded,
                    label: 'Save',
                    onPressed: controller.onSave,
                    enabled: !controller.isLoading,
                    color: scheme.primary,
                    active: true,
                  ),
                  if (ficId == null)
                    M3EToolbarAction(
                      icon: M3EIcons.content_paste,
                      label: 'Paste',
                      onPressed: controller.onPasteAndFetch,
                      enabled: !controller.isLoading,
                    ),
                  if (ficId != null)
                    M3EToolbarAction(
                      icon: M3EIcons.delete_rounded,
                      onPressed: controller.onDelete,
                      enabled: !controller.isLoading,
                      isDestructive: true,
                    ),
                ],
              ),
      ),
    );
  }
}

@RoutePage()
class AddScreen extends EditScreen {
  const new({super.key, @QueryParam() super.url}) : super(ficId: null);
}
