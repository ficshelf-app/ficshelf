import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/floating_dock.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/features/fics/edit/use_edit_controller.dart';
import 'package:ficshelf/features/fics/edit/widgets/edit_details_section.dart';
import 'package:ficshelf/features/fics/edit/widgets/edit_metadata_section.dart';
import 'package:ficshelf/features/fics/edit/widgets/edit_progress_section.dart';
import 'package:ficshelf/features/fics/edit/widgets/edit_review_section.dart';
import 'package:ficshelf/features/fics/edit/widgets/edit_source_section.dart';
import 'package:flutter/material.dart';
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
      bottomNavigationBar: AnimatedStickyActionBar(
        visible: controller.isInitialLoadComplete,
        actions: [
          if (controller.hasSource)
            StickyActionBarAction(
              label: 'Refresh from Source',
              icon: Icons.refresh_rounded,
              onPressed: controller.isLoading
                  ? null
                  : () => controller.onLoadFromUrl(form.sourceController.text),
              variant: .tonal,
              flex: 4,
            ),
          StickyActionBarAction(
            label: 'Save',
            icon: Icons.save_rounded,
            onPressed: controller.isLoading ? null : controller.onSave,
            flex: 2,
          ),
          if (ficId != null)
            StickyActionBarAction(
              icon: Icons.delete_rounded,
              onPressed: controller.isLoading ? null : controller.onDelete,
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
