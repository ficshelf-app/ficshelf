import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/features/edit/use_edit_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_details_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_metadata_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_progress_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_review_section.dart';
import 'package:ficshelf/features/edit/widgets/edit_source_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

@RoutePage()
class EditScreen extends HookWidget {
  final String? url;
  final String? ficId;

  const EditScreen({super.key, @QueryParam() this.url, @PathParam() this.ficId});

  @override
  Widget build(BuildContext context) {
    final controller = useEditController(ficId: ficId, url: url);
    final form = controller.form;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(ficId != null ? "Edit Fic" : "Add Fic"),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: controller.onClose),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              SingleChildScrollView(
                padding: .only(bottom: MediaQuery.paddingOf(context).bottom + 76),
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
                        EditSourceSection(form: form).paddingOnly(bottom: 16),
                        Row(
                          spacing: 12,
                          children: [
                            const Divider().expanded(),
                            Text('Manual Editing', style: Theme.of(context).textTheme.labelMedium),
                            const Divider().expanded(),
                          ],
                        ).paddingSymmetric(horizontal: 12).paddingOnly(bottom: 16),
                        EditDetailsSection(form: form).paddingOnly(bottom: 16),
                        EditProgressSection(form: form).paddingOnly(bottom: 16),
                        AppSection(
                          header: const AppSectionHeader(
                            title: "Organization",
                            subtitle: "Categorize your fics",
                          ),
                          child: Column(
                            spacing: 12,
                            children: [
                              ShelfSelectionFormField(
                                initialSelectedShelfIds: form.selectedShelfIds.value,
                                onChanged: (value) => form.selectedShelfIds.value = value,
                              ),
                            ],
                          ).paddingSymmetric(horizontal: 12),
                        ).paddingOnly(bottom: 16),
                        EditReviewSection(form: form).paddingOnly(bottom: 16),
                        EditMetadataSection(form: form),
                      ],
                    ),
                  ),
                ),
              ).expanded(),
            ],
          ),
          if (controller.isLoading) ...[
            const Opacity(
              opacity: 0.66,
              child: ModalBarrier(dismissible: false, color: Colors.black),
            ),
            Column(
              mainAxisSize: .min,
              children: [
                LoadingAnimationWidget.staggeredDotsWave(color: Colors.white, size: 72),
                const SizedBox(height: 16),
                const Text(
                  'Loading details...',
                  style: TextStyle(color: Colors.white, fontWeight: .w500),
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
                        if (controller.hasSource)
                          M3EToolbarAction(
                            icon: M3EIcons.refresh_rounded,
                            label: 'Refresh from Source',
                            onPressed: () => controller.onLoadFromUrl(form.sourceController.text),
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
                ),
              )
              .animate(target: controller.isInitialLoadComplete ? 1 : 0)
              .fadeIn(begin: 0, duration: 220.ms)
              .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack),
    );
  }
}

@RoutePage()
class AddScreen extends EditScreen {
  const AddScreen({super.key, @QueryParam() super.url}) : super(ficId: null);
}
