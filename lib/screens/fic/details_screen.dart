import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/api.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_image.dart';
import 'package:ficshelf/components/fic/fic_cover_shimmer.dart';
import 'package:ficshelf/components/forms/date_form_field.dart';
import 'package:ficshelf/components/forms/read_chapter_input.dart';
import 'package:ficshelf/components/forms/single_select_button.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:ficshelf/utils/convert_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class FicDetailsScreen extends HookWidget {
  final String ficId;

  const FicDetailsScreen({super.key, required this.ficId});

  @override
  Widget build(BuildContext context) {
    final client = useClient();
    var refreshTrigger = useRefreshTrigger();
    final errorReporter = useErrorReporter();

    final ficSnapshot = useFuture(
      useMemoized(
        () async => Fic.fromJson(await client.from('fics').select().eq('id', ficId).single()),
        [ficId, refreshTrigger.value],
      ),
    );

    final isLoading = ficSnapshot.isLoading && !ficSnapshot.hasData;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.surface,
        title: Column(
          mainAxisAlignment: .center,
          crossAxisAlignment: .start,
          children: isLoading
              ? [
                  const CustomShimmer(height: 16, width: 150),
                  const SizedBox(height: 4),
                  const CustomShimmer(height: 12, width: 100),
                ]
              : [
                  Text(ficSnapshot.data!.title, style: context.titleMedium),
                  Text(ficSnapshot.data!.author, style: context.bodySmall),
                ],
        ),
        actions: [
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
          IconButton(
            icon: const Icon(Icons.download_outlined),
            onPressed: () async {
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
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            isLoading
                ? const FicCoverShimmer(width: 200, height: 300).toCenter()
                : FicCoverImage(
                    title: ficSnapshot.data!.title,
                    author: ficSnapshot.data!.author,
                    width: 200,
                    height: 300,
                    titleFontSize: 18,
                    authorFontSize: 14,
                  ).toCenter(),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  SingleSelectButton(
                    label: null,
                    selected: ficSnapshot.data?.readStatus.value,
                    options: {
                      ReadStatus.unread.value: ReadStatus.unread.label,
                      ReadStatus.reading.value: ReadStatus.reading.label,
                      ReadStatus.finished.value: ReadStatus.finished.label,
                    },
                    hiddenOptions: {ReadStatus.abandoned.value: ReadStatus.abandoned.label},
                    onChanged: (newStatus) async {
                      try {
                        await client
                            .from('fics')
                            .update({
                              'read_status': newStatus,
                              'finished_at': newStatus == 'finished'
                                  ? DateTime.now().toIso8601String()
                                  : null,
                              'read_chapter': newStatus == 'finished'
                                  ? ficSnapshot.data!.chapters
                                  : ficSnapshot.data!.readChapter,
                            })
                            .eq('id', ficId);

                        refreshTrigger.value++;
                      } catch (e, stackTrace) {
                        if (context.mounted) {
                          errorReporter.handle(
                            e,
                            stackTrace,
                            context: context,
                            message: "Error updating status",
                          );
                        }
                      }
                    },
                  ),
                  if (ficSnapshot.data?.readStatus == ReadStatus.reading ||
                      ficSnapshot.data?.readStatus == ReadStatus.abandoned) ...[
                    const SizedBox(height: 8.0),
                    ReadChapterInput(
                      value: ficSnapshot.data!.readChapter ?? 1,
                      maxValue: ficSnapshot.data!.chapters ?? 1,
                      onChanged: (newValue) async {
                        try {
                          await client
                              .from('fics')
                              .update({'read_chapter': newValue})
                              .eq('id', ficId);
                          refreshTrigger.value++;
                        } catch (e, stackTrace) {
                          if (context.mounted) {
                            errorReporter.handle(
                              e,
                              stackTrace,
                              context: context,
                              message: "Error updating read chapter",
                            );
                          }
                        }
                      },
                    ),
                  ],
                  if (ficSnapshot.data?.readStatus == .finished) ...[
                    const SizedBox(height: 8.0),
                    DateFormField(
                      label: "Finished on",
                      useCompact: true,
                      initialDate: ficSnapshot.data!.finishedAt,
                      onDateSelected: (updated) async {
                        try {
                          await client
                              .from('fics')
                              .update({'finished_at': updated?.toIso8601String()})
                              .eq('id', ficId);

                          refreshTrigger.value++;
                        } catch (e, stackTrace) {
                          if (context.mounted) {
                            errorReporter.handle(
                              e,
                              stackTrace,
                              context: context,
                              message: "Error updating finished date",
                            );
                          }
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 12.0),
                  if (ficSnapshot.data?.description?.isNotEmpty ?? false)
                    GestureDetector(
                      onTap: isLoading
                          ? null
                          : () {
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
                      child: Column(
                        mainAxisSize: .min,
                        children: [
                          Text(
                            "Summary",
                            textAlign: .start,
                            style: context.titleMedium?.copyWith(fontWeight: .bold),
                          ),
                          const SizedBox(height: 8),
                          isLoading
                              ? Column(
                                  crossAxisAlignment: .stretch,
                                  spacing: 8,
                                  children: [
                                    for (var i = 0; i < 5; i++)
                                      const CustomShimmer(height: 14, width: 75, radius: 8),
                                  ],
                                )
                              : Text(
                                  ficSnapshot.data!.description!,
                                  maxLines: 15,
                                  overflow: .ellipsis,
                                  style: context.bodyMedium,
                                ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16.0),
                  Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .center,
                    children: [
                      Text(
                        "Review",
                        style: context.titleMedium?.copyWith(fontWeight: .bold),
                      ).paddingSymmetric(horizontal: 4),
                      StarRatingInput(
                        value: ficSnapshot.data?.rating ?? 0,
                        onChanged: (v) async {
                          try {
                            await client
                                .from('fics')
                                .update({'rating': v == 0 ? null : v})
                                .eq('id', ficId);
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
                      ).paddingSymmetric(horizontal: 4),
                      const SizedBox(height: 12.0),
                      Text(
                        ficSnapshot.data?.review?.isNotEmpty == true
                            ? ficSnapshot.data!.review!
                            : "No review yet.",
                        style: context.bodyMedium?.copyWith(
                          fontStyle: ficSnapshot.data?.review?.isNotEmpty == true
                              ? null
                              : FontStyle.italic,
                          color: ficSnapshot.data?.review?.isNotEmpty == true
                              ? null
                              : context.onSurface.withAlpha(128),
                        ),
                      ).paddingSymmetric(horizontal: 4),
                    ],
                  ),
                ],
              ).paddingAll(16.0),
            ),
            const SizedBox(height: 16.0),
            if (ficSnapshot.data?.tags.isNotEmpty ?? false) ...[
              Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Text(
                    "Tags",
                    style: context.titleMedium?.copyWith(fontWeight: .bold),
                  ).paddingStart(4),
                  Wrap(
                    spacing: 4.0,
                    runSpacing: -4.0,
                    alignment: .start,
                    children: [
                      for (final tag in ficSnapshot.data!.tags)
                        Chip(
                          label: Text(tag),
                          labelStyle: context.bodySmall?.copyWith(
                            color: context.onSecondaryContainer,
                          ),
                          backgroundColor: context.secondaryContainer,
                          visualDensity: .compact,
                          labelPadding: .zero,
                          padding: const .symmetric(horizontal: 4),
                        ),
                    ],
                  ),
                ],
              ).paddingSymmetric(horizontal: 12),
              const SizedBox(height: 16.0),
            ],
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: isLoading ? 8 : 0,
                children:
                    <Widget>[
                      Text("Metadata", style: context.titleMedium?.copyWith(fontWeight: .bold)),
                    ] +
                    (isLoading
                        ? [
                            for (var i = 0; i < 4; i++)
                              const CustomShimmer(height: 14, width: 75, radius: 8),
                          ]
                        : [
                            const SizedBox(height: 8),
                            Text(
                              "Words: ${NumberFormat.decimalPattern().format(ficSnapshot.data!.words)}",
                            ),
                            ...?ficSnapshot.data!.chapters?.convert(
                              (chapters) => [Text("Chapters: $chapters")],
                            ),
                            Text("Status: ${ficSnapshot.data!.status.label}"),
                            Text("Added: ${DateFormat.yMMMd().format(ficSnapshot.data!.addedAt)}"),
                            ...?ficSnapshot.data!.createdAt?.convert(
                              (createdAt) => [
                                Text("Created: ${DateFormat.yMMMd().format(createdAt)}"),
                              ],
                            ),
                            ...?ficSnapshot.data!.updatedAt?.convert(
                              (updatedAt) => [
                                Text("Updated: ${DateFormat.yMMMd().format(updatedAt)}"),
                              ],
                            ),
                            const SizedBox(height: 8.0),
                            if (ficSnapshot.data!.source != null)
                              InkWell(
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
                                child:
                                    (ficSnapshot.data!.source!.startsWith("http")
                                            ? RichText(
                                                textHeightBehavior: const TextHeightBehavior(
                                                  applyHeightToFirstAscent: false,
                                                  applyHeightToLastDescent: false,
                                                ),
                                                text: TextSpan(
                                                  style: context.bodyMedium,
                                                  children: [
                                                    const TextSpan(text: "Source: "),
                                                    TextSpan(
                                                      text: ficSnapshot.data!.source!,
                                                      style: TextStyle(
                                                        height: 1.5,
                                                        color: context.primary,
                                                        decoration: .underline,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Text(
                                                "Source: ${ficSnapshot.data!.source}",
                                                textHeightBehavior: const TextHeightBehavior(
                                                  applyHeightToFirstAscent: false,
                                                  applyHeightToLastDescent: false,
                                                ),
                                                style: context.bodyMedium?.copyWith(height: 1.5),
                                              ))
                                        .paddingOnly(bottom: 16),
                              ),
                          ]),
              ).paddingAll(16),
            ),
            const SizedBox(height: 16.0),
            ElevatedButton.icon(
              onPressed: isLoading
                  ? null
                  : () async {
                      final bool confirmDelete =
                          await showDialog(
                            context: context,
                            builder: (BuildContext dialogContext) {
                              return AlertDialog(
                                insetPadding: const EdgeInsets.symmetric(horizontal: 16),
                                title: const Text('Confirm Deletion'),
                                content: SizedBox(
                                  width: min(context.width - 32, 400),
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
                          await client.from('fics').delete().eq('id', ficId);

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
              style: ElevatedButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.delete_forever),
              label: const Text('Delete Fic'),
            ),
          ],
        ).paddingAll(16.0),
      ),
    );
  }
}
