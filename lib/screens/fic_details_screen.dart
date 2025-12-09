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
        ? Center(child: CircularProgressIndicator())
        : Scaffold(
            appBar: AppBar(
              title: Text(fic.value!.title),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined), // Edit icon
                  onPressed: () async {
                    await GoRouter.of(context).push(
                      '/edit_fic_details', // Assuming this is the route for EditFicDetailsScreen
                      extra: {'ficToEdit': fic.value, 'ficIdToEdit': ficId},
                    );
                    // Refresh fic details after returning from edit screen
                    _refreshFicDetails();
                  },
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Center(
                    child: SingleSelectButton(
                      label: null,
                      selected: readStatus.value,
                      options: {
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
                        if (readStatus.value != 'finished') {
                          finishedDate.value = DateTime.now();
                          await FirebaseFirestore.instance
                              .collection('fics')
                              .doc(ficId)
                              .update({'finished': finishedDate.value});

                          _refreshFicDetails();
                        }

                        refreshTrigger.value++;
                      },
                    ),
                  ),
                  if (readStatus.value == 'finished') ...[
                    const SizedBox(height: 16),
                    DateFormField(
                      label: "Finished On",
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
                  ],
                  const SizedBox(height: 24.0),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Details",
                            style: context.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: context.primary,
                            ),
                          ),
                          Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.title),
                                title: const Text('Title'),
                                subtitle: Text(fic.value!.title),
                              ),
                              ListTile(
                                leading: const Icon(Icons.person),
                                title: const Text('Author'),
                                subtitle: Text(fic.value!.author),
                              ),
                              ListTile(
                                leading: const Icon(Icons.text_fields),
                                title: const Text('Words'),
                                subtitle: Text(
                                  NumberFormat.decimalPattern().format(
                                    fic.value!.words,
                                  ),
                                ),
                              ),
                              ListTile(
                                leading: const Icon(Icons.list_alt),
                                title: const Text('Chapters'),
                                subtitle: Text(
                                  fic.value!.chapters?.toString() ?? 'N/A',
                                ),
                              ),
                              ListTile(
                                leading: const Icon(Icons.link),
                                title: const Text('Source'),
                                subtitle: Text(fic.value!.source),
                                onTap: () async {
                                  final uri = Uri.parse(fic.value!.source);
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri);
                                  } else {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Could not launch ${fic.value!.source}',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.info_outline),
                                title: const Text('Status'),
                                subtitle: Text(fic.value!.status),
                              ),
                              ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: const Text('Created'),
                                subtitle: Text(
                                  fic.value!.created != null
                                      ? DateFormat.yMMMd().format(
                                          fic.value!.created!,
                                        )
                                      : 'N/A',
                                ),
                              ),
                              ListTile(
                                leading: const Icon(Icons.update),
                                title: const Text('Updated'),
                                subtitle: Text(
                                  fic.value!.updated != null
                                      ? DateFormat.yMMMd().format(
                                          fic.value!.updated!,
                                        )
                                      : 'N/A',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
                          GoRouter.of(
                            context,
                          ).pop(); // Go back to the previous screen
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
                      foregroundColor: Colors.white, // White text
                      minimumSize: const Size.fromHeight(50), // Full width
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
