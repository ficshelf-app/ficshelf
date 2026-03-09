import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'dart:convert';

import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/components/read_progress_control.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/fics/details/components/details_header_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_summary_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_review_section.dart';
import 'package:ficshelf/routes/fics/details/components/details_metadata_section.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/utils/design_tokens.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  final String ficId;

  const DetailsScreen({super.key, @PathParam() required this.ficId});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final ficHub = getIt<FicHubService>();
    final shelvesDao = getIt<ShelvesDao>();

    final ficSnapshot = useStream(useMemoized(() => db.getFic(ficId).watchSingle(), [ficId]));
    final shelvesSnapshot = useStream(
      useMemoized(() => shelvesDao.getShelvesForFic(ficId).watch(), [ficId]),
    );

    final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;
    final shelves = shelvesSnapshot.data ?? [];

    Future<void> manageShelves() async {
      final currentShelfIds = shelves.map((s) => s.id).toList();
      final result = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => ShelfSelectionSheet(initialSelectedShelfIds: currentShelfIds),
      );

      if (result != null) {
        await shelvesDao.setFicShelves(ficId, result);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: isLoading
            ? const CustomShimmer(height: 16, width: 120)
            : Text(ficSnapshot.data!.title, style: context.titleMedium),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: .stretch,
              children: AnimateList(
                interval: 50.ms,
                effects: [
                  const FadeEffect(duration: Duration(milliseconds: 400)),
                  const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
                ],
                children: [
                  DetailsHeaderSection(
                    isLoading: isLoading,
                    fic: ficSnapshot.data,
                    shelves: shelves,
                    manageShelves: manageShelves,
                  ),

                  AppSection(
                    header: const AppSectionHeader(
                      title: "Reading Progress",
                      subtitle: "Track your current position",
                    ),
                    child: Card(
                      margin: const .symmetric(horizontal: AppSpacing.sm),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
                      child: isLoading
                          ? const CustomShimmer(
                              height: 100,
                              width: .infinity,
                            ).paddingAll(AppSpacing.md)
                          : ReadProgressControl(fic: ficSnapshot.data!).paddingAll(AppSpacing.md),
                    ),
                  ),

                  const SizedBox(height: 16),

                  DetailsSummarySection(isLoading: isLoading, fic: ficSnapshot.data),

                  const SizedBox(height: 16),

                  DetailsReviewSection(isLoading: isLoading, fic: ficSnapshot.data, ficId: ficId),

                  const SizedBox(height: 16),

                  // Tags Section
                  if (isLoading || (ficSnapshot.data?.tags.isNotEmpty ?? false))
                    AppSection(
                      header: const AppSectionHeader(title: "Tags"),
                      child: Card(
                        margin: const .symmetric(horizontal: AppSpacing.sm),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            isLoading
                                ? const Wrap(
                                    spacing: AppSpacing.xs,
                                    children: [
                                      CustomShimmer(height: 24, width: 80, radius: 16),
                                      CustomShimmer(height: 24, width: 60, radius: 16),
                                      CustomShimmer(height: 24, width: 100, radius: 16),
                                    ],
                                  )
                                : Wrap(
                                    spacing: AppSpacing.xs,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      for (final tag in jsonDecode(ficSnapshot.data!.tags))
                                        ActionChip(
                                          label: Text(
                                            tag,
                                            style: const TextStyle(fontSize: AppTypeScale.label),
                                          ),
                                          labelStyle: context.bodySmall?.copyWith(
                                            color: context.primary,
                                          ),
                                          onPressed: () =>
                                              context.router.navigate(LibraryRoute(q: tag)),
                                          visualDensity: .compact,
                                          materialTapTargetSize: .shrinkWrap,
                                          side: .none,
                                          padding: const .symmetric(
                                            horizontal: AppSpacing.xs,
                                            vertical: 0,
                                          ),
                                          backgroundColor: context.surface.alphaPercent(59),
                                        ),
                                    ],
                                  ),
                          ],
                        ).paddingAll(AppSpacing.md),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Metadata Section
                  DetailsMetadataSection(isLoading: isLoading, fic: ficSnapshot.data),

                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingDock(
              children: [
                FloatingDockButton(
                  label: 'Download eBook',
                  icon: Icons.download_rounded,
                  onPressed: () async {
                    AppNotifications.showInfo(context, 'Starting download...');

                    final path = await ficHub.downloadFic(.parse(ficSnapshot.data!.source!));

                    if (context.mounted) {
                      if (path != null && path.isNotEmpty) {
                        AppNotifications.showSuccess(context, 'Fic saved to $path');
                      } else {
                        AppNotifications.showInfo(context, 'Download cancelled.');
                      }
                    }
                  },
                  color: context.tertiary,
                ),
                FloatingDockButton(
                  label: 'Edit',
                  icon: Icons.edit_rounded,
                  onPressed: () async {
                    await context.router.push(EditRoute(ficId: ficId));
                  },
                  color: context.primary,
                ),
              ],
            ).paddingAll(AppSpacing.xl),
          ),
        ],
      ),
    );
  }
}
