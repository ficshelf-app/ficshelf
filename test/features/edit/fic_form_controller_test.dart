import 'package:drift/drift.dart' hide isNull;
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/test_harness.dart';

FicFormController createForm() => FicFormController(
  titleController: TextEditingController(),
  authorController: TextEditingController(),
  chaptersController: TextEditingController(),
  createdController: TextEditingController(),
  sourceController: TextEditingController(),
  descriptionController: TextEditingController(),
  updatedController: TextEditingController(),
  wordsController: TextEditingController(),
  reviewController: TextEditingController(),
  tagInputController: TextEditingController(),
  pairingInputController: TextEditingController(),
  fandomInputController: TextEditingController(),
  characterInputController: TextEditingController(),
  wordsFocusNode: FocusNode(),
  createdDate: ValueNotifier(null),
  updatedDate: ValueNotifier(null),
  finishedDate: ValueNotifier(null),
  status: ValueNotifier(FicStatus.complete),
  readStatus: ValueNotifier(ReadStatus.unread),
  rating: ValueNotifier(0),
  tags: ValueNotifier(const []),
  pairings: ValueNotifier(const []),
  fandoms: ValueNotifier(const []),
  characters: ValueNotifier(const []),
  selectedShelfIds: ValueNotifier(const []),
  readChapter: ValueNotifier(1),
  wordsFormatter: NumberFormat.decimalPattern(),
);

void main() {
  group('toCompanion readChapter', () {
    test('keeps the chapter of an abandoned fic', () {
      final form = createForm()
        ..applyFic(
          createTestFic(readStatus: .abandoned, readChapter: 5, chapters: 10),
          shelfIds: const [],
        );

      expect(form.toCompanion().readChapter, const Value(5));
    });

    test('saves the displayed chapter when switching unread to reading untouched', () {
      final form = createForm()
        ..applyFic(createTestFic().copyWith(readChapter: const Value(null)), shelfIds: const [])
        ..readStatus.value = .reading;

      expect(form.toCompanion().readChapter, const Value(1));
    });

    test('saves the total chapters for a finished fic', () {
      final form = createForm()
        ..applyFic(
          createTestFic(readStatus: .finished, readChapter: 3, chapters: 10),
          shelfIds: const [],
        );

      expect(form.toCompanion().readChapter, const Value(10));
    });

    test('leaves the stored chapter alone for an unread fic', () {
      final form = createForm()..applyFic(createTestFic(readChapter: 4), shelfIds: const []);

      expect(form.toCompanion().readChapter.present, isFalse);
    });
  });

  group('mergeTags', () {
    test('splits comma lists and trims', () {
      expect(mergeTags(['a'], ' b, c ,, '), ['a', 'b', 'c']);
    });

    test('ignores duplicates case-insensitively and keeps the first spelling', () {
      expect(mergeTags(['Fluff'], 'fluff'), ['Fluff']);
    });

    test('ignores duplicates within the batch', () {
      expect(mergeTags([], 'Angst, angst, ANGST'), ['Angst']);
    });
  });

  group('pairings, fandoms and characters', () {
    test('survive a save of an edited fic', () {
      final form = createForm()
        ..applyFic(
          createTestFic(
            pairings: '["Harry/Ginny"]',
            fandoms: '["Harry Potter"]',
            characters: '["Luna"]',
          ),
          shelfIds: const [],
        );

      final saved = form.toCompanion();
      expect(saved.pairings.value, '["Harry/Ginny"]');
      expect(saved.fandoms.value, '["Harry Potter"]');
      expect(saved.characters.value, '["Luna"]');
    });

    test('come from fetched metadata', () {
      final form = createForm()
        ..applyMeta(
          const FicMetadata(
            author: 'a',
            source: '',
            tags: ['Fluff'],
            title: 't',
            wordCount: 1,
            pairings: ['Harry/Ginny'],
            fandoms: ['Harry Potter'],
            characters: ['Luna'],
            site: .ao3,
            status: 'Ongoing',
          ),
        );

      final saved = form.toCompanion();
      expect(saved.tags.value, '["Fluff"]');
      expect(saved.pairings.value, '["Harry/Ginny"]');
      expect(saved.fandoms.value, '["Harry Potter"]');
      expect(saved.characters.value, '["Luna"]');
    });
  });

  group('commitPendingInputs', () {
    test('flows pending text into the saved lists and clears the inputs', () {
      final form = createForm()
        ..applyFic(createTestFic(tags: '["Fluff"]'), shelfIds: const [])
        ..tagInputController.text = 'fluff, Angst'
        ..pairingInputController.text = 'Harry/Ginny'
        ..fandomInputController.text = 'Harry Potter'
        ..characterInputController.text = 'Luna'
        ..commitPendingInputs();

      final saved = form.toCompanion();
      expect(saved.tags.value, '["Fluff","Angst"]');
      expect(saved.pairings.value, '["Harry/Ginny"]');
      expect(saved.fandoms.value, '["Harry Potter"]');
      expect(saved.characters.value, '["Luna"]');
      expect(form.tagInputController.text, isEmpty);
      expect(form.characterInputController.text, isEmpty);
    });
  });
}
