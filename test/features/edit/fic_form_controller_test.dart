import 'package:drift/drift.dart' hide isNull;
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
  wordsFocusNode: FocusNode(),
  createdDate: ValueNotifier(null),
  updatedDate: ValueNotifier(null),
  finishedDate: ValueNotifier(null),
  status: ValueNotifier(FicStatus.complete),
  readStatus: ValueNotifier(ReadStatus.unread),
  rating: ValueNotifier(0),
  tags: ValueNotifier(const []),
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
}
