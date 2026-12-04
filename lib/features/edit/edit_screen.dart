import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/core/widgets/floating_toolbar.dart';
import 'package:ficshelf/features/edit/use_edit_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_details_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_metadata_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_progress_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_review_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_source_section.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:ficshelf/prototype/responsive/responsive.dart';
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

    return PopScope(
      canPop: !controller.hasUnsavedChanges && !controller.isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.onClose();
      },
      child: Scaffold(
        extendBody: true,
        appBar: M3EAppBar.top(
          title: Text(ficId != null ? 'Edit fic' : 'Add fic'),
          leading: M3EIconButton(
            icon: const Icon(M3EIcons.close),
            tooltip: 'Close',
            onPressed: controller.isSaving ? null : controller.onClose,
            variant: .standard,
          ),
        ),
        body: ReadingColumn(
          child: Column(
            children: [
              SingleChildScrollView(
                padding: .only(bottom: AppChrome.shellScrollClearance(context)),
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: AnimateList(
                      interval: 50.ms,
                      effects: [
                        const FadeEffect(duration: Duration(milliseconds: 400)),
                        const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
                      ],
                      children: [
                        IgnorePointer(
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
                        ).paddingOnly(top: AppSpacing.sm),
                        const M3EDivider(
                          indent: AppSpacing.lg,
                          endIndent: AppSpacing.lg,
                        ).paddingSymmetric(vertical: AppSpacing.lg),
                        IgnorePointer(
                          ignoring: controller.isLoading,
                          child: EditDetailsSection(form: form),
                        ).paddingOnly(bottom: AppSpacing.lg),
                        EditProgressSection(form: form).paddingOnly(bottom: AppSpacing.lg),
                        AppSection.titled(
                          title: 'Shelves',
                          child: ShelfSelectionFormField(
                            labelText: 'Add to shelves',
                            initialSelectedShelfIds: form.selectedShelfIds.value,
                            onChanged: (value) => form.selectedShelfIds.value = value,
                            onCreateShelf: ShelfEditSheet.show,
                          ),
                        ).paddingOnly(bottom: AppSpacing.lg),
                        EditReviewSection(form: form).paddingOnly(bottom: AppSpacing.lg),
                        IgnorePointer(
                          ignoring: controller.isLoading,
                          child: EditMetadataSection(form: form),
                        ),
                      ],
                    ),
                  ),
                ),
              ).expanded(),
            ],
          ),
        ),
        bottomNavigationBar: FloatingToolbar(
          isReady: controller.isInitialLoadComplete,
          actions: [
            M3EToolbarAction(
              icon: M3EIcons.save_rounded,
              label: 'Save',
              onPressed: controller.onSave,
              enabled: !controller.isLoading,
              color: M3ETheme.of(context).colorScheme.primary,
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
