import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/api.dart';
import 'package:ficshelf/components/dashboard/dashboard_section.dart';
import 'package:ficshelf/components/dashboard/dashboard_section_header.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_image.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:ficshelf/components/fic/read_progress_control.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class FicDetailsScreen extends HookWidget {
  final int ficId;

  const FicDetailsScreen({super.key, required this.ficId});

  @override
  Widget build(BuildContext context) {
    final repository = useFicRepository();
    var refreshTrigger = useRefreshTrigger();
    final errorReporter = useErrorReporter();

    final ficSnapshot = useFuture(
      useMemoized(() async => await repository.getFic(ficId), [ficId, refreshTrigger.value]),
    );

    final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;

    return Scaffold(
      appBar: AppBar(
        title: isLoading
            ? const CustomShimmer(height: 16, width: 120)
            : Text(ficSnapshot.data!.title, style: context.titleMedium),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            onPressed: isLoading
                ? null
                : () async {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Starting download...')));

                    final path = await FicHub.downloadFic(Uri.parse(ficSnapshot.data!.source!));

                    if (context.mounted) {
                      if (path != null && path.isNotEmpty) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Fic saved to $path')));
                      } else {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('Download cancelled.')));
                      }
                    }
                  },
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: isLoading
                ? null
                : () async {
                    await GoRouter.of(context).push(
                      '/fics/edit',
                      extra: {'ficToEdit': ficSnapshot.data, 'ficIdToEdit': ficId},
                    );
                  },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => refreshTrigger.value++,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              // Cover and Title Section
              Column(
                children: [
                  isLoading
                      ? const FicCoverShimmer(width: 140, height: 210).toCenter()
                      : FicCoverImage(
                          title: ficSnapshot.data!.title,
                          author: ficSnapshot.data!.author,
                          width: 140,
                          height: 210,
                          titleFontSize: 14,
                          authorFontSize: 10,
                        ).toCenter(),
                  const SizedBox(height: 16),
                  if (!isLoading) ...[
                    Text(
                      ficSnapshot.data!.title,
                      style: context.titleLarge?.copyWith(fontWeight: .bold),
                      textAlign: .center,
                    ).paddingSymmetric(horizontal: 24),
                    Text(
                      ficSnapshot.data!.author,
                      style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                      textAlign: .center,
                    ),
                  ],
                ],
              ).paddingSymmetric(vertical: 24),

              // Update Section
              DashboardSection(
                header: const DashboardSectionHeader(
                  title: "Reading Progress",
                  subtitle: "Track your current position",
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: isLoading
                        ? const CustomShimmer(height: 100, width: double.infinity)
                        : ReadProgressControl(
                            fic: ficSnapshot.data!,
                            onUpdate: () => refreshTrigger.value++,
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Summary Section
              if (isLoading || (ficSnapshot.data?.description?.isNotEmpty == true))
                DashboardSection(
                  header: DashboardSectionHeader(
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
                                builder: (context) => SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: .min,
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          borderRadius: .circular(2),
                                          color: context.colorScheme.outline.withAlpha(128),
                                        ),
                                      ).paddingOnly(bottom: 16).toCenter(),
                                      Text("Summary", style: context.bodyLarge).bold().toCenter(),
                                      Text(
                                        ficSnapshot.data!.description!,
                                        style: context.bodyMedium,
                                      ).paddingOnly(top: 8, bottom: 16),
                                    ],
                                  ).paddingLTRB(16, 8, 16, 16),
                                ),
                              );
                            },
                            visualDensity: .compact,
                            side: .none,
                            backgroundColor: context.surface.withAlpha(150),
                          ),
                  ),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: isLoading
                          ? const Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 8,
                              children: [
                                CustomShimmer(height: 14, width: double.infinity),
                                CustomShimmer(height: 14, width: double.infinity),
                                CustomShimmer(height: 14, width: 200),
                              ],
                            )
                          : Text(
                              ficSnapshot.data!.description!,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                            ),
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // Review Section
              DashboardSection(
                header: const DashboardSectionHeader(title: "Review", subtitle: "Your thoughts"),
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
                          const CustomShimmer(height: 40, width: double.infinity)
                        else
                          StarRatingInput(
                            value: ficSnapshot.data?.rating ?? 0,
                            onChanged: (v) async {
                              try {
                                await repository.updateFicRating(ficId, v == 0 ? null : v);
                                refreshTrigger.value++;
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
                            textAlign: TextAlign.center,
                            style: context.bodyMedium?.copyWith(
                              fontStyle: ficSnapshot.data?.review?.isNotEmpty == true
                                  ? null
                                  : FontStyle.italic,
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
                DashboardSection(
                  header: const DashboardSectionHeader(title: "Tags"),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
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
                                    for (final tag in ficSnapshot.data!.tags)
                                      ActionChip(
                                        label: Text(tag, style: const TextStyle(fontSize: 11)),
                                        labelStyle: context.bodySmall?.copyWith(
                                          color: context.primary,
                                        ),
                                        onPressed: () => GoRouter.of(context).go('/fics?tag=$tag'),
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        side: BorderSide.none,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 0,
                                        ),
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
              DashboardSection(
                header: const DashboardSectionHeader(
                  title: "Metadata",
                  subtitle: "Additional info",
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        if (isLoading)
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 8,
                            children: [
                              CustomShimmer(height: 14, width: 150),
                              CustomShimmer(height: 14, width: 120),
                              CustomShimmer(height: 14, width: 180),
                            ],
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              _MetadataRow(label: "Status", value: ficSnapshot.data!.status.label),
                              _MetadataRow(
                                label: "Added",
                                value: DateFormat.yMMMd().format(ficSnapshot.data!.addedAt),
                              ),
                              if (ficSnapshot.data!.createdAt != null)
                                _MetadataRow(
                                  label: "Created",
                                  value: DateFormat.yMMMd().format(ficSnapshot.data!.createdAt!),
                                ),
                              if (ficSnapshot.data!.updatedAt != null)
                                _MetadataRow(
                                  label: "Updated",
                                  value: DateFormat.yMMMd().format(ficSnapshot.data!.updatedAt!),
                                ),
                              if (ficSnapshot.data!.source != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Row(
                                    children: [
                                      Text(
                                        "Source: ",
                                        style: context.bodySmall
                                            ?.copyWith(color: context.onSurfaceVariant),
                                      ),
                                      Flexible(
                                        child: InkWell(
                                          onTap: !ficSnapshot.data!.source!.startsWith("http")
                                              ? null
                                              : () async {
                                                  final uri = Uri.parse(ficSnapshot.data!.source!);
                                                  if (!await launchUrl(uri)) {
                                                    if (!context.mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Could not launch ${ficSnapshot.data!.source}',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                          child: Text(
                                            ficSnapshot.data!.source!,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.bodySmall?.copyWith(
                                              color: ficSnapshot.data!.source!.startsWith("http")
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

              const SizedBox(height: 16),
              if (!isLoading)
                DashboardSection(
                  header: const DashboardSectionHeader(
                    title: "Danger Zone",
                    subtitle: "Destructive actions",
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final bool confirmDelete =
                                await showDialog(
                                  context: context,
                                  builder: (BuildContext dialogContext) {
                                    return AlertDialog(
                                      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
                                      title: const Text('Confirm Deletion'),
                                      content: SizedBox(
                                        width: 400,
                                        child: Text(
                                          'Are you sure you want to delete "${ficSnapshot.data!.title}"?\n\nThis action cannot be undone.',
                                        ),
                                      ),
                                      actions: <Widget>[
                                        TextButton(
                                          onPressed: () => Navigator.of(dialogContext).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.of(dialogContext).pop(true),
                                          style: TextButton.styleFrom(
                                            backgroundColor: context.error,
                                            foregroundColor: context.onError,
                                          ),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    );
                                  },
                                ) ??
                                false;

                            if (confirmDelete) {
                              try {
                                await repository.deleteFic(ficId);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Fic deleted successfully!')),
                                );
                                refreshTrigger.value++;
                                GoRouter.of(context).pop();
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
                          icon: Icon(Icons.delete_outline, color: context.error),
                          label: Text("Delete Fic", style: TextStyle(color: context.error)),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: context.error.withAlpha(100)),
                            padding: const EdgeInsets.all(16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 48),
            ],
          ),
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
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
