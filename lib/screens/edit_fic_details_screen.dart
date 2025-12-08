import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/api.dart';
import 'package:fic_tracker/components/clearable_text_form_field.dart';
import 'package:fic_tracker/components/date_form_field.dart';
import 'package:fic_tracker/components/loading_overlay.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:fic_tracker/models/fic_doc.dart'; // Import the Fic model

class EditFicDetailsScreen extends HookWidget {
  final String? url;
  final FicDoc? ficToEdit; // New: Fic object to edit
  final String? ficIdToEdit; // New: ID of the fic to edit

  const EditFicDetailsScreen({
    super.key,
    this.url,
    this.ficToEdit,
    this.ficIdToEdit,
  });

  @override
  Widget build(BuildContext context) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final titleController = useTextEditingController();
    final authorController = useTextEditingController();
    final authorUrlController = useTextEditingController();
    final chaptersController = useTextEditingController();
    final createdController = useTextEditingController();
    final sourceController = useTextEditingController();

    final summaryController = useTextEditingController();
    final updatedController = useTextEditingController();
    final wordsController = useTextEditingController();

    final createdDate = useState<DateTime?>(null);
    final updatedDate = useState<DateTime?>(null);
    final finishedDate = useState<DateTime?>(null);
    final isCompleted = useState(false);
    final selectedReadState = useState("unread");

    final isLoading = useState(false);

    Future<void> saveFic() async {
      if (formKey.currentState!.validate()) {
        isLoading.value = true;

        try {
          final ficData = {
            'addedBy': FirebaseAuth.instance.currentUser!.uid,
            'title': titleController.text,
            'author': authorController.text,
            'authorUrl': authorUrlController.text,
            'chapters': int.tryParse(chaptersController.text),
            'created': createdDate.value != null
                ? Timestamp.fromDate(createdDate.value!)
                : null,
            'source': sourceController.text,
            'status': isCompleted.value ? 'complete' : 'ongoing',
            'description':
                summaryController.text, // Assuming description is summary
            'updated': updatedDate.value != null
                ? Timestamp.fromDate(updatedDate.value!)
                : null,
            'words': int.tryParse(wordsController.text),
            'readStatus': selectedReadState.value,
            'finished':
                selectedReadState.value == "finished" &&
                    finishedDate.value != null
                ? Timestamp.fromDate(finishedDate.value!)
                : null,
          };

          if (ficIdToEdit != null) {
            // Update existing fic
            await FirebaseFirestore.instance
                .collection('fics')
                .doc(ficIdToEdit)
                .update(ficData);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Fic updated successfully!')),
            );
          } else {
            // Add new fic
            ficData['added'] =
                FieldValue.serverTimestamp(); // Only for new fics
            await FirebaseFirestore.instance.collection('fics').add(ficData);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Fic added successfully!')),
            );
          }

          context.pop();
        } catch (e) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error saving fic: $e')));
        } finally {
          isLoading.value = false;
        }
      }
    }

    useEffect(() {
      void initializeFields() async {
        if (ficToEdit != null) {
          // Editing existing fic
          titleController.text = ficToEdit!.title;
          authorController.text = ficToEdit!.author;
          authorUrlController.text = ficToEdit!.authorUrl ?? "";
          chaptersController.text = ficToEdit!.chapters?.toString() ?? "";

          createdDate.value = ficToEdit!.created;
          createdController.text =
              ficToEdit!.created?.toIso8601String().substring(0, 10) ?? "";

          sourceController.text = ficToEdit!.source;
          isCompleted.value = ficToEdit!.status == 'complete';
          summaryController.text =
              ficToEdit!.summary?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), "") ??
              "";

          updatedDate.value = ficToEdit!.updated;
          updatedController.text =
              ficToEdit!.updated?.toIso8601String().substring(0, 10) ?? "";

          wordsController.text = ficToEdit!.words.toString();
          selectedReadState.value =
              ficToEdit!.readStatus; // Assuming readStatus exists in Fic
          // finishedDate.value = ficToEdit!.finishedAt; // Assuming finishedAt exists in Fic
          // This part needs adjustment based on how finishedAt is stored in Fic.
          // For now, I'll rely on fetching it from Firestore if it's not directly in Fic model.
        } else if (url != null) {
          // Adding new fic from URL
          isLoading.value = true;
          try {
            final fic = await FicHub.fetchFicMetadata(Uri.parse(url!));
            titleController.text = fic.meta.title;
            authorController.text = fic.meta.author;
            authorUrlController.text = fic.meta.authorUrl ?? "";
            chaptersController.text = fic.meta.chapters?.toString() ?? "";

            createdDate.value = fic.meta.created;
            createdController.text =
                fic.meta.created?.toIso8601String().substring(0, 10) ?? "";

            sourceController.text = fic.meta.source;
            isCompleted.value = fic.meta.status == 'complete';
            summaryController.text =
                fic.meta.description?.replaceAll(
                  RegExp(r'<[^>]*>|&[^;]+;'),
                  "",
                ) ??
                "";

            updatedDate.value = fic.meta.updated;
            updatedController.text =
                fic.meta.updated?.toIso8601String().substring(0, 10) ?? "";

            wordsController.text = fic.meta.words.toString();
          } catch (e) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error fetching fic: $e'),
                action: SnackBarAction(
                  label: 'Retry',
                  onPressed: () => initializeFields(),
                ),
              ),
            );
          } finally {
            isLoading.value = false;
          }
        }
      }

      initializeFields();
      return null;
    }, [url, ficToEdit]);

    return Scaffold(
      body: LoadingOverlay(
        isLoading: isLoading.value,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 0, 8.0),
              child: Row(
                children: [
                  Text(
                    ficIdToEdit != null ? "Edit Fic" : "Add Fic",
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Spacer(),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      ClearableTextFormField(
                        controller: titleController,
                        labelText: 'Title',
                        helperText: 'e.g., The Adventures of Sherlock Holmes',
                        required: true,
                        validator: (value) =>
                            value!.isEmpty ? 'Please enter a title' : null,
                      ),
                      ClearableTextFormField(
                        controller: authorController,
                        labelText: 'Author',
                        helperText: 'e.g., Arthur Conan Doyle',
                        required: true,
                        validator: (value) =>
                            value!.isEmpty ? 'Please enter an author' : null,
                      ),
                      ClearableTextFormField(
                        controller: authorUrlController,
                        labelText: 'Author URL',
                        helperText:
                            'e.g., https://archiveofourown.org/users/example',
                      ),
                      ClearableTextFormField(
                        controller: summaryController,
                        labelText: 'Summary',
                        helperText: 'A brief description of the fanfiction',
                        maxLines: 5,
                      ),
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: ClearableTextFormField(
                              controller: chaptersController,
                              labelText: 'Chapters',
                              helperText: 'e.g., 25',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) {
                                if (value != null && value.isNotEmpty) {
                                  if (int.tryParse(value) == null) {
                                    return 'Please enter a valid number';
                                  }
                                }
                                return null;
                              },
                            ),
                          ),
                          Expanded(
                            child: ClearableTextFormField(
                              controller: wordsController,
                              labelText: 'Words',
                              helperText: 'e.g., 50000',
                              required: true,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter the word count';
                                }
                                if (int.tryParse(value) == null) {
                                  return 'Please enter a valid number';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: ClearableTextFormField(
                              controller: createdController,
                              labelText: 'Created',
                              helperText: 'Select date',
                              readOnly: true,
                              onTap: () async {
                                DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      createdDate.value ?? DateTime.now(),
                                  firstDate: DateTime(1970),
                                  lastDate: DateTime.now(),
                                );
                                if (pickedDate != null) {
                                  createdDate.value = pickedDate;
                                  createdController.text = pickedDate
                                      .toIso8601String()
                                      .substring(0, 10);
                                }
                              },
                            ),
                          ),
                          Expanded(
                            child: ClearableTextFormField(
                              controller: updatedController,
                              labelText: 'Updated',
                              helperText: 'Select date',
                              readOnly: true,
                              onTap: () async {
                                DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      updatedDate.value ?? DateTime.now(),
                                  firstDate: DateTime(1970),
                                  lastDate: DateTime.now(),
                                );
                                if (pickedDate != null) {
                                  updatedDate.value = pickedDate;
                                  updatedController.text = pickedDate
                                      .toIso8601String()
                                      .substring(0, 10);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      ClearableTextFormField(
                        controller: sourceController,
                        labelText: 'Source',
                        helperText: 'URL to fic or site where you found it',
                        required: true,
                        validator: (value) =>
                            value!.isEmpty ? 'Please enter a source' : null,
                      ),
                      SwitchListTile(
                        title: const Text('Completed'),
                        value: isCompleted.value,
                        onChanged: (bool value) {
                          isCompleted.value = value;
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      Text(
                        "Read State",
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SegmentedButton(
                        direction: .horizontal,
                        selected: {selectedReadState.value},
                        multiSelectionEnabled: false,
                        emptySelectionAllowed: false,
                        segments: [
                          ButtonSegment(
                            value: "unread",
                            label: const Text('Unread'),
                          ),
                          ButtonSegment(
                            value: "in-progress",
                            label: const Text('In Progress'),
                          ),
                          ButtonSegment(
                            value: "finished",
                            label: const Text('Finished'),
                          ),
                        ],
                        onSelectionChanged: (value) => {
                          selectedReadState.value = value.first,
                        },
                      ),
                      if (selectedReadState.value == "finished")
                        DateFormField(
                          onDateSelected: (updated) =>
                              finishedDate.value = updated,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: FilledButton.icon(
                onPressed: isLoading.value ? null : saveFic,
                icon: const Icon(Icons.save),
                label: const Text('Save Fic'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
