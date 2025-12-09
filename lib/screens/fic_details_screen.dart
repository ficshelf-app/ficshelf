import 'package:awesome_extensions/awesome_extensions_dart.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/date_form_field.dart';
import 'package:fic_tracker/components/fic_cover_image.dart';
import 'package:fic_tracker/components/single_select_button.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:fic_tracker/models/refresh_required.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart'; // Import url_launcher

class FicDetailsScreen extends HookWidget {
  final String ficId;

  const FicDetailsScreen({super.key, required this.ficId});

  // Helper widget to build a detail row
  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: context.bodyMedium?.copyWith(
                color: onTap != null ? context.primary : null,
                decoration: onTap != null ? TextDecoration.underline : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ).paddingSymmetric(vertical: 4.0, horizontal: 16.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fic = useState<Fic?>(null);
    final readStatus = useState<String?>(null);
    final finishedDate = useState<DateTime?>(null);

    Future<void> _refreshFicDetails() async {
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
      _refreshFicDetails();

      return null;
    }, [ficId]);

    var refreshTrigger = useRefreshTrigger();

    return fic.value == null
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
            appBar: AppBar(
              backgroundColor: context.surface,
              title: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fic.value!.title, style: TextStyle(fontSize: 16.0)),
                  Text(fic.value!.author, style: TextStyle(fontSize: 14.0)),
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

                    _refreshFicDetails();
                  },
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: FicCoverImage(
                      title: fic.value!.title,
                      author: fic.value!.author,
                      width: 200,
                      height: 300,
                      titleFontSize: 18,
                      authorFontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 1,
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

                            _refreshFicDetails(); // Refresh to ensure UI consistency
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

                              _refreshFicDetails();

                              refreshTrigger.value++;
                            },
                          ),
                        const SizedBox(height: 12.0),
                        if (fic.value!.description != null &&
                            fic.value!.description!.isNotEmpty)
                          InkWell(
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
                                      ).paddingAll(16),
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
                          children: fic.value!.tags
                              .map(
                                (tag) => Chip(
                                  label: Text(tag),
                                  backgroundColor: context.primaryFixed
                                      .withAlpha(196),
                                  visualDensity: VisualDensity.compact,
                                  labelPadding: EdgeInsets.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ).paddingSymmetric(horizontal: 12),
                    const SizedBox(height: 16.0),
                  ],
                  Card(
                    elevation: 1,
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
                        const SizedBox(height: 8.0),
                        ...(fic.value!.source == null
                            ? []
                            : [
                                InkWell(
                                  onTap: !fic.value!.source!.startsWith("http")
                                      ? null
                                      : () async {
                                          final uri = Uri.parse(
                                            fic.value!.source!,
                                          );
                                          if (await canLaunchUrl(uri)) {
                                            await launchUrl(uri);
                                          } else {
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
                                  child: fic.value!.source!.startsWith("http")
                                      ? RichText(
                                          textHeightBehavior:
                                              TextHeightBehavior(
                                                applyHeightToFirstAscent: false,
                                                applyHeightToLastDescent: false,
                                              ),
                                          text: TextSpan(
                                            children: [
                                              TextSpan(text: "Source: "),
                                              TextSpan(
                                                text: fic.value!.source!,
                                                style: const TextStyle(
                                                  height: 1.5,
                                                  color: Colors.blue,
                                                  decoration:
                                                      TextDecoration.underline,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : Text(
                                          "Source: ${fic.value!.source}",
                                          textHeightBehavior:
                                              TextHeightBehavior(
                                                applyHeightToFirstAscent: false,
                                                applyHeightToLastDescent: false,
                                              ),
                                          style: context.bodyMedium?.copyWith(
                                            height: 1.5,
                                          ),
                                        ),
                                ),
                              ]),
                        const SizedBox(height: 16.0),
                      ],
                    ).paddingLTRB(16.0, 16.0, 16.0, 0),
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
                                      foregroundColor: Colors.red,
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
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Delete Fic'),
                  ),
                ],
              ),
            ),
          );
  }
}
