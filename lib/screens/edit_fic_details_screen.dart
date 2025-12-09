import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/api.dart';
import 'package:fic_tracker/components/clearable_text_form_field.dart';
import 'package:fic_tracker/components/date_form_field.dart';
import 'package:fic_tracker/components/single_select_button.dart';
import 'package:fic_tracker/components/tag_list_form_field.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:fic_tracker/models/refresh_required.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class EditFicDetailsScreen extends HookWidget {
  final String? url;
  final Fic? ficToEdit;
  final String? ficIdToEdit;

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
    final chaptersController = useTextEditingController();
    final createdController = useTextEditingController();
    final sourceController = useTextEditingController();

    final descriptionController = useTextEditingController();
    final updatedController = useTextEditingController();
    final wordsController = useTextEditingController();

    final createdDate = useState<DateTime?>(null);
    final updatedDate = useState<DateTime?>(null);
    final finishedDate = useState<DateTime?>(DateTime.now());
    final status = useState<String?>(null);
    final selectedReadState = useState("unread");
    final tags = useState<List<String>>(const []);

    final isLoading = useState(false);

    String? nullIfEmpty(String? value) =>
        value == null || value.isEmpty ? null : value;

    Future<void> saveFic(void Function() onSuccess) async {
      if (formKey.currentState!.validate()) {
        isLoading.value = true;

        try {
          final ficData = {
            'addedBy': FirebaseAuth.instance.currentUser!.uid,
            'title': titleController.text,
            'author': authorController.text,
            'chapters': int.tryParse(chaptersController.text),
            'created': createdDate.value != null
                ? Timestamp.fromDate(createdDate.value!)
                : null,
            'source': nullIfEmpty(sourceController.text),
            'status': status.value,
            'description': nullIfEmpty(descriptionController.text),
            'updated': updatedDate.value != null
                ? Timestamp.fromDate(updatedDate.value!)
                : null,
            'words': int.tryParse(wordsController.text),
            'tags': tags.value,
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

          onSuccess();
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

    void loadFieldsFromUrl(String url) async {
      isLoading.value = true;
      try {
        final meta = await FicHub.fetchFicMetadata(Uri.parse(url));
        titleController.text = meta.title;
        authorController.text = meta.author;
        chaptersController.text = meta.chapters?.toString() ?? "";

        createdDate.value = meta.created;
        createdController.text =
            meta.created?.toIso8601String().substring(0, 10) ?? "";

        sourceController.text = meta.source;
        status.value = meta.status;
        descriptionController.text =
            meta.description?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), "") ?? "";

        updatedDate.value = meta.updated;
        updatedController.text =
            meta.updated?.toIso8601String().substring(0, 10) ?? "";

        tags.value = meta.tags;

        wordsController.text = meta.words.toString();
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching fic: $e'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => loadFieldsFromUrl(url),
            ),
          ),
        );
      } finally {
        isLoading.value = false;
      }
    }

    void initializeFields() async {
      if (ficToEdit != null) {
        titleController.text = ficToEdit!.title;
        authorController.text = ficToEdit!.author;
        chaptersController.text = ficToEdit!.chapters?.toString() ?? "";

        createdDate.value = ficToEdit!.created;
        createdController.text =
            ficToEdit!.created?.toIso8601String().substring(0, 10) ?? "";

        sourceController.text = ficToEdit!.source ?? "";
        status.value = ficToEdit!.status;
        descriptionController.text =
            ficToEdit!.description?.replaceAll(
              RegExp(r'<[^>]*>|&[^;]+;'),
              "",
            ) ??
            "";

        updatedDate.value = ficToEdit!.updated;
        updatedController.text =
            ficToEdit!.updated?.toIso8601String().substring(0, 10) ?? "";

        tags.value = ficToEdit!.tags;

        wordsController.text = ficToEdit!.words.toString();
        selectedReadState.value = ficToEdit!.readStatus;
      } else if (url != null) {
        loadFieldsFromUrl(url!);
      }
    }

    useEffect(() {
      initializeFields();
      return null;
    }, [url, ficToEdit]);

    var refreshTrigger = useRefreshTrigger();

    return Scaffold(
      appBar: AppBar(
        title: Text(ficIdToEdit != null ? "Edit Fic" : "Add Fic"),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => GoRouter.of(context).pop(),
        ),
        actions: [
          if (url != null || sourceController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh_outlined),
              onPressed: () => url != null
                  ? loadFieldsFromUrl(url!)
                  : loadFieldsFromUrl(sourceController.text),
            ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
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
                          controller: descriptionController,
                          labelText: 'Description',
                          helperText: 'A brief summary of the fanfiction',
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
                        TagListFormField(
                          initialTags: tags.value,
                          onChanged: (value) => tags.value = value,
                          helperText: 'e.g., Angst, F/M, Ship, etc.',
                          labelText: 'Tags',
                        ),
                        ClearableTextFormField(
                          controller: sourceController,
                          labelText: 'Source',
                          helperText: 'URL to fic or site where you found it',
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
                                onClear: () {
                                  updatedDate.value = null;
                                },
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
                                onClear: () {
                                  updatedDate.value = null;
                                },
                                onTap: () async {
                                  DateTime? pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        updatedDate.value ?? DateTime.now(),
                                    firstDate: DateTime(0),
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
                        SingleSelectButton(
                          label: "Fic Status",
                          selected: status.value,
                          options: {
                            "ongoing": "Ongoing",
                            "complete": "Completed",
                          },
                          onChanged: (value) => status.value = value,
                        ),
                        SingleSelectButton(
                          label: "Read Status",
                          selected: selectedReadState.value,
                          options: {
                            "unread": "Unread",
                            "reading": "Reading",
                            "finished": "Finished",
                          },
                          onChanged: (value) =>
                              selectedReadState.value = value!,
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
                  onPressed: isLoading.value
                      ? null
                      : () => saveFic(() {
                          refreshTrigger.value++;
                          GoRouter.of(context).pop();
                        }),
                  icon: const Icon(Icons.save),
                  label: const Text('Save Fic'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ],
          ),
          if (isLoading.value)
            const Opacity(
              opacity: 0.8,
              child: ModalBarrier(dismissible: false, color: Colors.black),
            ),
          if (isLoading.value) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
