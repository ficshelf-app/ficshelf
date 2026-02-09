import 'package:auto_route/auto_route.dart';
import 'dart:convert';

import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:ficshelf/services/fichub_service.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/components/read_progress_control.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage()
class DetailsScreen extends HookWidget {
  final String ficId;

  const DetailsScreen({super.key, @PathParam() required this.ficId});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();
    final ficHub = getIt<FicHubService>();
    final shelfService = getIt<ShelfService>();

    final ficSnapshot = useStream(useMemoized(() => db.getFic(ficId).watchSingle(), [ficId]));
    final shelvesSnapshot = useStream(
      useMemoized(() => shelfService.getShelvesForFic(ficId).watch(), [ficId]),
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
        await shelfService.setFicShelves(ficId, result);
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
                  Column(
                    children: [
                      isLoading
                          ? const CustomShimmer(width: 140, height: 210, radius: 8).toCenter()
                          : FicCover(
                                  title: ficSnapshot.data!.title,
                                  author: ficSnapshot.data!.author,
                                  width: 140,
                                  height: 210,
                                  titleFontSize: 16,
                                  authorFontSize: 12,
                                )
                                .toCenter()
                                .animate(onPlay: (controller) => controller.repeat())
                                .shimmer(
                                  delay: 3.seconds,
                                  duration: 2.seconds,
                                  color: context.primary.withAlpha(20),
                                  angle: 45,
                                ),
                      const SizedBox(height: 16),
                      if (!isLoading) ...[
                        Text(
                          ficSnapshot.data!.title,
                          style: context.titleLarge?.copyWith(fontWeight: .bold),
                          textAlign: .center,
                        ).paddingSymmetric(horizontal: 24),
                        InkWell(
                          onTap: () {
                            context.router.replace(LibraryRoute(q: ficSnapshot.data!.author));
                          },
                          child: Text(
                            ficSnapshot.data!.author,
                            style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                            textAlign: .center,
                          ),
                        ),
                      ],
                      if (!isLoading)
                        if (shelves.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: .center,
                            children: shelves.map((shelf) {
                              final color = ShelfColors.parseColor(shelf.color);
                              return ActionChip(
                                avatar: Icon(
                                  ShelfIcons.getIcon(shelf.icon),
                                  size: 16,
                                  color: color ?? context.primary,
                                ),
                                label: Text(
                                  shelf.name,
                                  style: context.bodyMedium?.copyWith(
                                    fontWeight: .w500,
                                    color: context.onSurface,
                                  ),
                                ),
                                onPressed: manageShelves,
                                backgroundColor: context.surface,
                                side: BorderSide(
                                  color:
                                      color?.withValues(alpha: 0.3) ??
                                      context.outline.withValues(alpha: 0.3),
                                ),
                                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                              );
                            }).toList(),
                          ).paddingOnly(top: 12, left: 24, right: 24)
                        else
                          ActionChip(
                            avatar: Icon(Icons.add_rounded, size: 16, color: context.primary),
                            label: Text(
                              'Add to Shelf',
                              style: context.bodyMedium?.copyWith(
                                color: context.primary,
                                fontWeight: .w500,
                              ),
                            ),
                            onPressed: manageShelves,
                            backgroundColor: context.surfaceContainerLow,
                            side: BorderSide(color: context.primary.withValues(alpha: 0.2)),
                            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                          ).paddingOnly(top: 12),
                    ],
                  ).paddingSymmetric(vertical: 24),

                  AppSection(
                    header: const AppSectionHeader(
                      title: "Reading Progress",
                      subtitle: "Track your current position",
                    ),
                    child: Card(
                      margin: const .symmetric(horizontal: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                      child: Padding(
                        padding: const .all(12),
                        child: isLoading
                            ? const CustomShimmer(height: 100, width: .infinity)
                            : ReadProgressControl(fic: ficSnapshot.data!),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (isLoading || (ficSnapshot.data?.description?.isNotEmpty == true))
                    AppSection(
                      header: AppSectionHeader(
                        title: "Summary",
                        action: isLoading
                            ? null
                            : ActionChip(
                                padding: const .symmetric(horizontal: 8, vertical: 4),
                                materialTapTargetSize: .shrinkWrap,
                                label: Text(
                                  "View All",
                                  style: TextStyle(fontSize: 12, color: context.primary),
                                ),
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    useSafeArea: true,
                                    useRootNavigator: true,
                                    builder: (context) => CustomFilterSheet(
                                      title: "Summary",
                                      child: Text(
                                        ficSnapshot.data!.description!,
                                        style: context.bodyMedium,
                                      ),
                                    ),
                                  );
                                },
                                visualDensity: .compact,
                                side: .none,
                                backgroundColor: context.surface.withAlpha(150),
                              ),
                      ),
                      child: Card(
                        margin: const .symmetric(horizontal: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                        child: Padding(
                          padding: const .all(12),
                          child: isLoading
                              ? const Column(
                                  crossAxisAlignment: .stretch,
                                  spacing: 8,
                                  children: [
                                    CustomShimmer(height: 14, width: .infinity),
                                    CustomShimmer(height: 14, width: .infinity),
                                    CustomShimmer(height: 14, width: 200),
                                  ],
                                )
                              : Text(
                                  ficSnapshot.data!.description!,
                                  maxLines: 5,
                                  overflow: .ellipsis,
                                  style: context.bodyMedium?.copyWith(
                                    color: context.onSurfaceVariant,
                                  ),
                                ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  AppSection(
                    header: const AppSectionHeader(title: "Review", subtitle: "Your thoughts"),
                    child: Card(
                      margin: const .symmetric(horizontal: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                      child: Padding(
                        padding: const .all(12),
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            if (isLoading)
                              const CustomShimmer(height: 40, width: .infinity)
                            else
                              StarRatingFormField(
                                value: ficSnapshot.data?.rating ?? 0,
                                onChanged: (v) async {
                                  try {
                                    await db.updateRating(ficId, v == 0 ? null : v);
                                  } catch (e, stackTrace) {
                                    if (context.mounted) {
                                      errorReporter.handle(
                                        e,
                                        stackTrace,
                                        context: context,
                                        message: "Error updating rating",
                                      );
                                    }
                                  }
                                },
                              ).toCenter(),
                            const SizedBox(height: 12),
                            if (isLoading)
                              const CustomShimmer(height: 14, width: 100).toCenter()
                            else
                              Text(
                                ficSnapshot.data?.review?.isNotEmpty == true
                                    ? ficSnapshot.data!.review!
                                    : "No review yet.",
                                textAlign: .center,
                                style: context.bodyMedium?.copyWith(
                                  fontStyle: ficSnapshot.data?.review?.isNotEmpty == true
                                      ? null
                                      : .italic,
                                  color: context.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tags Section
                  if (isLoading || (ficSnapshot.data?.tags.isNotEmpty ?? false))
                    AppSection(
                      header: const AppSectionHeader(title: "Tags"),
                      child: Card(
                        margin: const .symmetric(horizontal: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                        child: Padding(
                          padding: const .all(12),
                          child: Column(
                            crossAxisAlignment: .stretch,
                            children: [
                              isLoading
                                  ? const Wrap(
                                      spacing: 4,
                                      children: [
                                        CustomShimmer(height: 24, width: 80, radius: 16),
                                        CustomShimmer(height: 24, width: 60, radius: 16),
                                        CustomShimmer(height: 24, width: 100, radius: 16),
                                      ],
                                    )
                                  : Wrap(
                                      spacing: 4.0,
                                      runSpacing: 4.0,
                                      children: [
                                        for (final tag in jsonDecode(ficSnapshot.data!.tags))
                                          ActionChip(
                                            label: Text(tag, style: const TextStyle(fontSize: 11)),
                                            labelStyle: context.bodySmall?.copyWith(
                                              color: context.primary,
                                            ),
                                            onPressed: () =>
                                                context.router.navigate(LibraryRoute(q: tag)),
                                            visualDensity: .compact,
                                            materialTapTargetSize: .shrinkWrap,
                                            side: .none,
                                            padding: const .symmetric(horizontal: 4, vertical: 0),
                                            backgroundColor: context.surface.withAlpha(150),
                                          ),
                                      ],
                                    ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Metadata Section
                  AppSection(
                    header: const AppSectionHeader(title: "Metadata", subtitle: "Additional info"),
                    child: Card(
                      margin: const .symmetric(horizontal: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                      child: Padding(
                        padding: const .all(12),
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            if (isLoading)
                              const Column(
                                crossAxisAlignment: .stretch,
                                spacing: 8,
                                children: [
                                  CustomShimmer(height: 14, width: 150),
                                  CustomShimmer(height: 14, width: 120),
                                  CustomShimmer(height: 14, width: 180),
                                ],
                              )
                            else
                              Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  _MetadataRow(
                                    label: "Words",
                                    value: NumberFormat.decimalPattern().format(
                                      ficSnapshot.data!.words,
                                    ),
                                  ),
                                  if (ficSnapshot.data!.chapters != null)
                                    _MetadataRow(
                                      label: "Chapters",
                                      value: ficSnapshot.data!.chapters.toString(),
                                    ),
                                  _MetadataRow(
                                    label: "Status",
                                    value: ficSnapshot.data!.status.label,
                                  ),
                                  _MetadataRow(
                                    label: "Added",
                                    value: DateFormat.yMMMd().format(
                                      ficSnapshot.data!.addedAt.toLocal(),
                                    ),
                                  ),
                                  if (ficSnapshot.data!.createdAt != null)
                                    _MetadataRow(
                                      label: "Created",
                                      value: DateFormat.yMMMd().format(
                                        ficSnapshot.data!.createdAt!.toLocal(),
                                      ),
                                    ),
                                  if (ficSnapshot.data!.updatedAt != null)
                                    _MetadataRow(
                                      label: "Updated",
                                      value: DateFormat.yMMMd().format(
                                        ficSnapshot.data!.updatedAt!.toLocal(),
                                      ),
                                    ),
                                  if (ficSnapshot.data!.source != null)
                                    Padding(
                                      padding: const .only(top: 12),
                                      child: Row(
                                        children: [
                                          Text(
                                            "Source: ",
                                            style: context.bodySmall?.copyWith(
                                              color: context.onSurfaceVariant,
                                            ),
                                          ),
                                          Flexible(
                                            child: InkWell(
                                              onTap: !ficSnapshot.data!.source!.startsWith("http")
                                                  ? null
                                                  : () async {
                                                      final Uri uri = .parse(
                                                        ficSnapshot.data!.source!,
                                                      );
                                                      if (!await launchUrl(uri)) {
                                                        if (!context.mounted) return;
                                                        AppNotifications.showError(
                                                          context,
                                                          'Could not launch ${ficSnapshot.data!.source}',
                                                        );
                                                      }
                                                    },
                                              child: Text(
                                                ficSnapshot.data!.source!,
                                                overflow: .ellipsis,
                                                style: context.bodySmall?.copyWith(
                                                  color:
                                                      ficSnapshot.data!.source!.startsWith("http")
                                                      ? context.primary
                                                      : context.onSurfaceVariant,
                                                  decoration:
                                                      ficSnapshot.data!.source!.startsWith("http")
                                                      ? TextDecoration.underline
                                                      : null,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
          if (!isLoading)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const .all(24.0),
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
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetadataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Text(label, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
          Text(value, style: context.bodySmall?.copyWith(fontWeight: .bold)),
        ],
      ),
    );
  }
}
