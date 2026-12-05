import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/domain/fic_metadata_companion.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/date_formats.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

List<String> mergeTags(List<String> tags, String raw) {
  final merged = [...tags];
  final seen = {for (final tag in tags) tag.toLowerCase()};
  for (final candidate in raw.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty)) {
    if (seen.add(candidate.toLowerCase())) merged.add(candidate);
  }
  return merged;
}

class FicFormController {
  const new({
    required this.titleController,
    required this.authorController,
    required this.chaptersController,
    required this.createdController,
    required this.sourceController,
    required this.descriptionController,
    required this.updatedController,
    required this.wordsController,
    required this.reviewController,
    required this.tagInputController,
    required this.pairingInputController,
    required this.fandomInputController,
    required this.characterInputController,
    required this.wordsFocusNode,
    required this.createdDate,
    required this.updatedDate,
    required this.finishedDate,
    required this.status,
    required this.readStatus,
    required this.rating,
    required this.tags,
    required this.pairings,
    required this.fandoms,
    required this.characters,
    required this.selectedShelfIds,
    required this.readChapter,
    required this.wordsFormatter,
  });
  final TextEditingController titleController;
  final TextEditingController authorController;
  final TextEditingController chaptersController;
  final TextEditingController createdController;
  final TextEditingController sourceController;
  final TextEditingController descriptionController;
  final TextEditingController updatedController;
  final TextEditingController wordsController;
  final TextEditingController reviewController;
  final TextEditingController tagInputController;
  final TextEditingController pairingInputController;
  final TextEditingController fandomInputController;
  final TextEditingController characterInputController;
  final FocusNode wordsFocusNode;
  final ValueNotifier<DateTime?> createdDate;
  final ValueNotifier<DateTime?> updatedDate;
  final ValueNotifier<DateTime?> finishedDate;
  final ValueNotifier<FicStatus> status;
  final ValueNotifier<ReadStatus> readStatus;
  final ValueNotifier<int> rating;
  final ValueNotifier<List<String>> tags;
  final ValueNotifier<List<String>> pairings;
  final ValueNotifier<List<String>> fandoms;
  final ValueNotifier<List<String>> characters;
  final ValueNotifier<List<String>> selectedShelfIds;
  final ValueNotifier<int> readChapter;
  final NumberFormat wordsFormatter;

  Listenable get changes => Listenable.merge([
    titleController,
    authorController,
    chaptersController,
    createdController,
    sourceController,
    descriptionController,
    updatedController,
    wordsController,
    reviewController,
    tagInputController,
    pairingInputController,
    fandomInputController,
    characterInputController,
    finishedDate,
    status,
    readStatus,
    rating,
    tags,
    pairings,
    fandoms,
    characters,
    selectedShelfIds,
    readChapter,
  ]);

  bool get hasSource => sourceController.text.isNotEmpty;

  void commitPendingInputs() {
    for (final (list, input) in [
      (tags, tagInputController),
      (pairings, pairingInputController),
      (fandoms, fandomInputController),
      (characters, characterInputController),
    ]) {
      list.value = mergeTags(list.value, input.text);
      input.clear();
    }
  }

  FicsCompanion toCompanion() {
    final chapters = int.tryParse(chaptersController.text) ?? 1;
    return FicsCompanion(
      title: Value(titleController.text),
      author: Value(authorController.text),
      words: Value(int.tryParse(wordsController.text.replaceAll(',', ''))!),
      source: Value(_nullIfEmpty(sourceController.text)),
      description: Value(_nullIfEmpty(descriptionController.text)),
      chapters: Value(chapters),
      status: Value(status.value),
      readStatus: Value(readStatus.value),
      rating: Value(rating.value > 0 ? rating.value : null),
      review: Value(_nullIfEmpty(reviewController.text)),
      createdAt: Value(createdDate.value),
      updatedAt: Value(updatedDate.value),
      finishedAt: Value(
        readStatus.value == .finished && finishedDate.value != null ? finishedDate.value! : null,
      ),
      readChapter: switch (readStatus.value) {
        .reading || .abandoned => Value(readChapter.value),
        .finished => Value(chapters),
        _ => const Value.absent(),
      },
      tags: Value(jsonEncode(tags.value)),
      pairings: Value(jsonEncode(pairings.value)),
      fandoms: Value(jsonEncode(fandoms.value)),
      characters: Value(jsonEncode(characters.value)),
    );
  }

  void applyMeta(FicMetadata meta) {
    final fetched = meta.toFicsCompanion();
    titleController.text = fetched.title.value;
    authorController.text = fetched.author.value;
    chaptersController.text = fetched.chapters.value.toString();
    createdDate.value = fetched.createdAt.value;
    createdController.text = _dateText(fetched.createdAt.value);
    sourceController.text = fetched.source.value ?? '';
    status.value = fetched.status.value;
    descriptionController.text = fetched.description.value ?? '';
    updatedDate.value = fetched.updatedAt.value;
    updatedController.text = _dateText(fetched.updatedAt.value);
    tags.value = meta.tags;
    pairings.value = meta.pairings;
    fandoms.value = meta.fandoms;
    characters.value = meta.characters;
    wordsController.text = wordsFormatter.format(fetched.words.value);
  }

  void applyFic(Fic fic, {required List<String> shelfIds}) {
    titleController.text = fic.title;
    authorController.text = fic.author;
    chaptersController.text = fic.chapters?.toString() ?? '1';
    createdDate.value = fic.createdAt;
    createdController.text = _dateText(fic.createdAt);
    sourceController.text = fic.source ?? '';
    status.value = fic.status;
    descriptionController.text = plainTextDescription(fic.description);
    updatedDate.value = fic.updatedAt;
    updatedController.text = _dateText(fic.updatedAt);
    tags.value = fic.tagList;
    pairings.value = fic.pairingList;
    fandoms.value = fic.fandomList;
    characters.value = fic.characterList;
    wordsController.text = wordsFormatter.format(fic.words);
    readStatus.value = fic.readStatus;
    finishedDate.value = fic.finishedAt ?? DateTime.now().toUtc();
    rating.value = fic.rating ?? 0;
    reviewController.text = fic.review ?? '';
    readChapter.value = fic.readChapter ?? 1;
    selectedShelfIds.value = shelfIds;
  }

  static String? _nullIfEmpty(String? value) => value == null || value.isEmpty ? null : value;

  static String _dateText(DateTime? date) => date == null ? '' : formatDay(date);
}

FicFormController useFicFormController() {
  final titleController = useTextEditingController();
  final authorController = useTextEditingController();
  final chaptersController = useTextEditingController();
  final createdController = useTextEditingController();
  final sourceController = useTextEditingController();
  final descriptionController = useTextEditingController();
  final updatedController = useTextEditingController();
  final wordsController = useTextEditingController();
  final reviewController = useTextEditingController();
  final tagInputController = useTextEditingController();
  final pairingInputController = useTextEditingController();
  final fandomInputController = useTextEditingController();
  final characterInputController = useTextEditingController();
  final wordsFocusNode = useFocusNode();

  useListenable(sourceController);

  final wordsFormatter = useMemoized(NumberFormat.decimalPattern);
  final createdDate = useState<DateTime?>(null);
  final updatedDate = useState<DateTime?>(null);
  final finishedDate = useState<DateTime?>(DateTime.now().toUtc());
  final status = useState(FicStatus.complete);
  final readStatus = useState(ReadStatus.unread);
  final rating = useState(0);
  final tags = useState<List<String>>(const []);
  final pairings = useState<List<String>>(const []);
  final fandoms = useState<List<String>>(const []);
  final characters = useState<List<String>>(const []);
  final selectedShelfIds = useState<List<String>>(const []);
  final readChapter = useState(1);

  useEffect(() {
    void formatWords() {
      if (!wordsFocusNode.hasFocus) {
        final value = int.tryParse(wordsController.text.replaceAll(',', ''));
        if (value != null) {
          wordsController.text = wordsFormatter.format(value);
        }
        return;
      }

      wordsController.text = wordsController.text.replaceAll(',', '');
    }

    wordsFocusNode.addListener(formatWords);
    return () => wordsFocusNode.removeListener(formatWords);
  }, [wordsFocusNode, wordsController, wordsFormatter]);

  return FicFormController(
    titleController: titleController,
    authorController: authorController,
    chaptersController: chaptersController,
    createdController: createdController,
    sourceController: sourceController,
    descriptionController: descriptionController,
    updatedController: updatedController,
    wordsController: wordsController,
    reviewController: reviewController,
    tagInputController: tagInputController,
    pairingInputController: pairingInputController,
    fandomInputController: fandomInputController,
    characterInputController: characterInputController,
    wordsFocusNode: wordsFocusNode,
    createdDate: createdDate,
    updatedDate: updatedDate,
    finishedDate: finishedDate,
    status: status,
    readStatus: readStatus,
    rating: rating,
    tags: tags,
    pairings: pairings,
    fandoms: fandoms,
    characters: characters,
    selectedShelfIds: selectedShelfIds,
    readChapter: readChapter,
    wordsFormatter: wordsFormatter,
  );
}
