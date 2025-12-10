import 'package:awesome_extensions/awesome_extensions_dart.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/fic/fic_cover_image.dart';
import 'package:fic_tracker/components/forms/date_form_field.dart';
import 'package:fic_tracker/components/forms/single_select_button.dart';
import 'package:fic_tracker/hooks/refresh_trigger_hook.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart'; // Import url_launcher

class FicDetailsScreen extends HookWidget {
  final String ficId;

  const FicDetailsScreen({super.key, required this.ficId});

  @override
  Widget build(BuildContext context) {
    final fic = useState<Fic?>(null);
    final readStatus = useState<String?>(null);
    final finishedDate = useState<DateTime?>(null);

    Future<void> refreshFicDetails() async {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('fics')
          .doc(ficId)
          .get();
      if (docSnapshot.exists) {
        fic.value = Fic.fromJson(docSnapshot.id, docSnapshot.data()!);
        readStatus.value = fic.value!.readStatus;
        finishedDate.value = fic.value!.finished;
      }
    }

    useEffect(() {
      refreshFicDetails();

      return null;
    }, [ficId]);

    var refreshTrigger = useRefreshTrigger();

    return fic.value == null
        ? const CircularProgressIndicator().toCenter()
        : Scaffold(
            appBar: AppBar(
              backgroundColor: context.surface,
              title: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fic.value!.title, style: context.titleMedium),
                  Text(fic.value!.author, style: context.bodySmall),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    await GoRouter.of(context).push(
                      '/edit_fic_details',
                      extra: {'ficToEdit': fic.value, 'ficIdToEdit': ficId},
                    );

                    refreshFicDetails();
                  },
                ),
              ],
            ),
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FicCoverImage(
                    title: fic.value!.title,
                    author: fic.value!.author,
                    width: 200,
                    height: 300,
                    titleFontSize: 18,
                    authorFontSize: 14,
                  ).toCenter(),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 1,
                    color: Theme.of(context).brightness == .dark
                        ? context.surfaceVariant
                        : null,
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .stretch,
                      children: [
                        SingleSelectButton(
                          label: null,
                          selected: readStatus.value,
                          options: const {
                            "unread": "Unread",
                            "reading": "Reading",
                            "finished": "Finished",
                          },
                          onChanged: (newStatus) async {
                            readStatus.value = newStatus;
                            await FirebaseFirestore.instance
                                .collection('fics')
                                .doc(ficId)
                                .update({'readStatus': readStatus.value});
                            // Only update finished date if status is 'finished' and date is not already set
                            if (readStatus.value == 'finished' &&
                                finishedDate.value == null) {
                              finishedDate.value = DateTime.now();
                              await FirebaseFirestore.instance
                                  .collection('fics')
                                  .doc(ficId)
                                  .update({'finished': finishedDate.value});
                            } else if (readStatus.value != 'finished') {
                              // Clear finished date if status is not 'finished'
                              finishedDate.value = null;
                              await FirebaseFirestore.instance
                                  .collection('fics')
                                  .doc(ficId)
                                  .update({'finished': null});
                            }

                            refreshFicDetails(); // Refresh to ensure UI consistency
                            refreshTrigger.value++;
                          },
                        ),
                        const SizedBox(height: 4.0),
                        if (readStatus.value == 'finished')
                          DateFormField(
                            label: "Finished on",
                            useCompact: true,
                            initialDate: finishedDate.value,
                            onDateSelected: (updated) {
                              finishedDate.value = updated;
                              FirebaseFirestore.instance
                                  .collection('fics')
                                  .doc(ficId)
                                  .update({'finished': finishedDate.value});

                              refreshFicDetails();

                              refreshTrigger.value++;
                            },
                          ),
                        const SizedBox(height: 12.0),
                        if (fic.value!.description != null &&
                            fic.value!.description!.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                showDragHandle: true,
                                builder: (context) => SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: .min,
                                    children: [
                                      AppBar(
                                        automaticallyImplyLeading: false,
                                        backgroundColor: Colors.transparent,
                                        centerTitle: true,
                                        title: const Text("Summary"),
                                      ),
                                      Text(
                                        fic.value!.description!,
                                        style: context.bodyMedium,
                                      ).paddingLTRB(16, 16, 16, 64),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              mainAxisSize: .min,
                              children: [
                                Text(
                                  "Summary",
                                  textAlign: .start,
                                  style: context.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  fic.value!.description!,
                                  maxLines: 15,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ).paddingAll(16.0),
                  ),
                  const SizedBox(height: 16.0),
                  if (fic.value!.tags.isNotEmpty) ...[
                    Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .stretch,
                      children: [
                        Text(
                          "Tags",
                          style: context.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ).paddingStart(4),
                        Wrap(
                          spacing: 4.0,
                          runSpacing: -4.0,
                          alignment: .start,
                          children: [
                            for (final tag in fic.value!.tags)
                              Chip(
                                label: Text(tag),
                                labelStyle: context.bodySmall?.copyWith(
                                  color: context.onPrimaryContainer,
                                ),
                                backgroundColor: context.primaryContainer,
                                visualDensity: VisualDensity.compact,
                                labelPadding: EdgeInsets.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ).paddingSymmetric(horizontal: 12),
                    const SizedBox(height: 16.0),
                  ],
                  Card(
                    elevation: 1,
                    color: Theme.of(context).brightness == .dark
                        ? context.surfaceVariant
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(
                          "Metadata",
                          style: context.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        Text(
                          "Words: ${NumberFormat.decimalPattern().format(fic.value!.words)}",
                        ),
                        ...(fic.value!.chapters == null
                            ? []
                            : [Text("Chapters: ${fic.value!.chapters}")]),
                        Text("Status: ${fic.value!.status.capitalize}"),
                        Text(
                          "Added: ${DateFormat.yMMMd().format(fic.value!.added)}",
                        ),
                        ...(fic.value!.created == null
                            ? []
                            : [
                                Text(
                                  "Created: ${DateFormat.yMMMd().format(fic.value!.created!)}",
                                ),
                              ]),
                        ...(fic.value!.updated == null
                            ? []
                            : [
                                Text(
                                  "Last Updated: ${DateFormat.yMMMd().format(fic.value!.updated!)}",
                                ),
                              ]),
                        if (fic.value!.source != null)
                          InkWell(
                            onTap: !fic.value!.source!.startsWith("http")
                                ? null
                                : () async {
                                    final uri = Uri.parse(fic.value!.source!);
                                    if (!await launchUrl(uri)) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Could not launch ${fic.value!.source}',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            child:
                                (fic.value!.source!.startsWith("http")
                                        ? RichText(
                                            textHeightBehavior:
                                                const TextHeightBehavior(
                                                  applyHeightToFirstAscent:
                                                      false,
                                                  applyHeightToLastDescent:
                                                      false,
                                                ),
                                            text: TextSpan(
                                              style: context.bodyMedium,
                                              children: [
                                                const TextSpan(
                                                  text: "Source: ",
                                                ),
                                                TextSpan(
                                                  text: fic.value!.source!,
                                                  style: TextStyle(
                                                    height: 1.5,
                                                    color: context.primary,
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : Text(
                                            "Source: ${fic.value!.source}",
                                            textHeightBehavior:
                                                const TextHeightBehavior(
                                                  applyHeightToFirstAscent:
                                                      false,
                                                  applyHeightToLastDescent:
                                                      false,
                                                ),
                                            style: context.bodyMedium?.copyWith(
                                              height: 1.5,
                                            ),
                                          ))
                                    .paddingOnly(top: 8, bottom: 16),
                          )
                        else
                          const SizedBox(height: 8.0),
                      ],
                    ).paddingAll(16),
                  ),
                  const SizedBox(height: 16.0),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final bool confirmDelete =
                          await showDialog(
                            context: context,
                            builder: (BuildContext dialogContext) {
                              return AlertDialog(
                                title: const Text('Confirm Deletion'),
                                content: Text(
                                  'Are you sure you want to delete "${fic.value!.title}"? This action cannot be undone.',
                                ),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(true),
                                    style: TextButton.styleFrom(
                                      foregroundColor: context.error,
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
                          await FirebaseFirestore.instance
                              .collection('fics')
                              .doc(ficId)
                              .delete();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fic deleted successfully!'),
                            ),
                          );

                          refreshTrigger.value++;
                          GoRouter.of(context).pop();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error deleting fic: $e')),
                          );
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
