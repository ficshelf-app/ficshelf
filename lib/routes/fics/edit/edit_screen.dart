import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/components/fields/shelf_selection_form_field.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_details_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_metadata_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_progress_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_review_section.dart';
import 'package:ficshelf/routes/fics/edit/components/edit_source_section.dart';
import 'package:ficshelf/routes/fics/edit/hooks/use_fic_form_controller.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/run_confirmed_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final form = useFicFormController();
    final ficHub = getIt<MetadataService>();
    final shelvesDao = getIt<ShelvesDao>();

    final isLoading = useState(false);
    final isInitialLoadComplete = useState(ficId == null && url == null);

    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();

    Future<void> saveFic() async {
      if (formKey.currentState!.validate()) {
        isLoading.value = true;

        try {
          final ficData = form.toCompanion();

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
          await shelvesDao.setFicShelves(savedFicId, form.selectedShelfIds.value);
          await HapticFeedback.mediumImpact();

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
        form.applyMeta(meta);
      } on UnsupportedUrlError catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);

        if (context.mounted) {
          AppNotifications.showError(
            context,
            'This URL isn\'t supported yet. Currently supports AO3, FanFiction.net, and SIYE.',
          );
        }
      } on AuthRequiredError {
        if (context.mounted) {
          AppNotifications.showError(
            context,
            'This AO3 work requires login. Add your session token in Settings.',
            secondaryAction: AppNotificationAction(
              label: 'Enter Manually',
              onPressed: () {
                if (context.mounted) {
                  form.sourceController.text = url;
                }
              },
            ),
          );
        }
      } on StoryNotFoundError catch (e, stackTrace) {
        if (context.mounted) {
          errorReporter.log(e, stackTrace);
          AppNotifications.showError(context, 'Story not found. Check the URL and try again.');
        }
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);

        if (context.mounted) {
          AppNotifications.showError(
            context,
            'Error fetching fic metadata. Try entering details manually.',
            secondaryAction: AppNotificationAction(
              label: 'Enter Manually',
              onPressed: () {
                if (context.mounted) {
                  form.sourceController.text = url;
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
        form.applyFic(fic, shelfIds: shelves.map((s) => s.id).toList(growable: false));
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
            await HapticFeedback.selectionClick();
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
          if (isLoading.value) ...[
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
        visible: isInitialLoadComplete.value,
        actions: [
          if (form.hasSource)
            StickyActionBarAction(
              label: 'Refresh from Source',
              icon: Icons.refresh_rounded,
              onPressed: isLoading.value
                  ? null
                  : () => loadFieldsFromUrl(form.sourceController.text),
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
                            'Are you sure you want to delete "${form.titleController.text}" by ${form.authorController.text}?\n\nYou can restore it later from Settings > Deleted Fics.',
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
