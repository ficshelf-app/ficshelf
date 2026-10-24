import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/features/edit/use_edit_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_details_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_metadata_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_progress_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_review_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_source_section.dart';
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
    final scheme = M3ETheme.of(context).colorScheme;

    return PopScope(
      canPop: !controller.hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.onClose();
      },
      child: Scaffold(
        extendBody: true,
        appBar: M3EAppBar.top(
          title: Text(ficId != null ? 'Edit Fic' : 'Add Fic'),
          leading: M3EIconButton(
            icon: const Icon(M3EIcons.close),
            tooltip: 'Close',
            onPressed: controller.onClose,
            variant: .standard,
          ),
        ),
        body: Stack(
          children: [
            Column(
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
                          EditSourceSection(
                            form: form,
                            isLoading: controller.isLoading,
                            onFetch: controller.onLoadFromUrl,
                            onPasteAndFetch: ficId == null ? controller.onPasteAndFetch : null,
                          ).paddingOnly(top: 8),
                          const M3EDivider(
                            indent: AppSpacing.lg,
                            endIndent: AppSpacing.lg,
                          ).paddingSymmetric(vertical: AppSpacing.lg),
                          EditDetailsSection(form: form).paddingOnly(bottom: AppSpacing.lg),
                          EditProgressSection(form: form).paddingOnly(bottom: AppSpacing.lg),
                          EditSection(
                            title: 'Shelves',
                            child: ShelfSelectionFormField(
                              labelText: 'Add to shelves',
                              initialSelectedShelfIds: form.selectedShelfIds.value,
                              onChanged: (value) => form.selectedShelfIds.value = value,
                            ),
                          ).paddingOnly(bottom: AppSpacing.lg),
                          EditReviewSection(form: form).paddingOnly(bottom: AppSpacing.lg),
                          EditMetadataSection(form: form),
                        ],
                      ),
                    ),
                  ),
                ).expanded(),
              ],
            ),
            if (controller.isLoading) ...[
              ModalBarrier(dismissible: false, color: scheme.scrim.alphaPercent(66)),
              Column(
                mainAxisSize: .min,
                spacing: AppSpacing.lg,
                children: [
                  M3ELoadingIndicator(color: scheme.primary, size: 72),
                  Text(
                    'Loading details...',
                    style: M3ETheme.of(context).typeScale.titleMedium
                        .copyWith(color: scheme.onSurface),
                  ),
                ],
              ).toCenter(),
            ],
          ],
        ),
        bottomNavigationBar:
            Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                  ),
                  // Height-constrained like the shell bar: the floating
                  // toolbar's internal Align otherwise stretches the
                  // bottomNavigationBar slot and centers the pill vertically.
                  child: SizedBox(
                    height: AppChrome.toolbarHeight,
                    child: Align(
                      alignment: .bottomCenter,
                      child: M3EToolbar(
                        labelMode: .always,
                        actions: [
                          M3EToolbarAction(
                            icon: M3EIcons.save_rounded,
                            label: 'Save',
                            onPressed: controller.onSave,
                            enabled: !controller.isLoading,
                            active: true,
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
                  ),
                )
                .animate(target: controller.isInitialLoadComplete ? 1 : 0)
                .fadeIn(begin: 0, duration: 220.ms)
                .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack),
      ),
    );
  }
}

@RoutePage()
class AddScreen extends EditScreen {
  const new({super.key, @QueryParam() super.url}) : super(ficId: null);
}
