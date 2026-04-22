import 'dart:convert';

import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

@immutable
class FicDraft {
  final String title;
  final String author;
  final String chaptersText;
  final DateTime? createdDate;
  final String source;
  final FicStatus status;
  final String description;
  final DateTime? updatedDate;
  final List<String> tags;
  final int words;
  final ReadStatus readStatus;
  final DateTime? finishedDate;
  final int rating;
  final String review;
  final int readChapter;
  final List<String> selectedShelfIds;

  const FicDraft({
    required this.title,
    required this.author,
    required this.chaptersText,
    required this.createdDate,
    required this.source,
    required this.status,
    required this.description,
    required this.updatedDate,
    required this.tags,
    required this.words,
    required this.readStatus,
    required this.finishedDate,
    required this.rating,
    required this.review,
    required this.readChapter,
    required this.selectedShelfIds,
  });

  factory FicDraft.initial() {
    return FicDraft(
      title: '',
      author: '',
      chaptersText: '1',
      createdDate: null,
      source: '',
      status: .complete,
      description: '',
      updatedDate: null,
      tags: const [],
      words: 0,
      readStatus: .unread,
      finishedDate: DateTime.now().toUtc(),
      rating: 0,
      review: '',
      readChapter: 0,
      selectedShelfIds: const [],
    );
  }

  factory FicDraft.fromMeta(
    Meta meta, {
    required ReadStatus readStatus,
    required DateTime? finishedDate,
    required int rating,
    required String review,
    required int readChapter,
    required List<String> selectedShelfIds,
  }) {
    return FicDraft(
      title: meta.title,
      author: meta.author,
      chaptersText: meta.chapters?.toString() ?? '1',
      createdDate: meta.created,
      source: meta.source,
      status: .fromValue(meta.status),
      description: _plainTextDescription(meta.description),
      updatedDate: meta.updated,
      tags: meta.tags,
      words: meta.words,
      readStatus: readStatus,
      finishedDate: finishedDate,
      rating: rating,
      review: review,
      readChapter: readChapter,
      selectedShelfIds: selectedShelfIds,
    );
  }

  factory FicDraft.fromFic(Fic fic, {required List<String> selectedShelfIds}) {
    final parsedTags = jsonDecode(fic.tags);
    return FicDraft(
      title: fic.title,
      author: fic.author,
      chaptersText: fic.chapters?.toString() ?? '1',
      createdDate: fic.createdAt,
      source: fic.source ?? '',
      status: fic.status,
      description: _plainTextDescription(fic.description),
      updatedDate: fic.updatedAt,
      tags: parsedTags is List ? parsedTags.cast<String>() : const [],
      words: fic.words,
      readStatus: fic.readStatus,
      finishedDate: fic.finishedAt ?? DateTime.now().toUtc(),
      rating: fic.rating ?? 0,
      review: fic.review ?? '',
      readChapter: fic.readChapter ?? 0,
      selectedShelfIds: selectedShelfIds,
    );
  }

  void applyToControllers({
    required TextEditingController titleController,
    required TextEditingController authorController,
    required TextEditingController chaptersController,
    required TextEditingController createdController,
    required TextEditingController sourceController,
    required TextEditingController descriptionController,
    required TextEditingController updatedController,
    required TextEditingController wordsController,
    required TextEditingController reviewController,
    required ValueNotifier<DateTime?> createdDateState,
    required ValueNotifier<DateTime?> updatedDateState,
    required ValueNotifier<DateTime?> finishedDateState,
    required ValueNotifier<FicStatus> statusState,
    required ValueNotifier<ReadStatus> readStatusState,
    required ValueNotifier<int> ratingState,
    required ValueNotifier<List<String>> tagsState,
    required ValueNotifier<int> readChapterState,
    required ValueNotifier<List<String>> selectedShelfIdsState,
    required NumberFormat wordsFormatter,
  }) {
    titleController.text = title;
    authorController.text = author;
    chaptersController.text = chaptersText;
    createdDateState.value = createdDate;
    createdController.text = _dateText(createdDate);
    sourceController.text = source;
    statusState.value = status;
    descriptionController.text = description;
    updatedDateState.value = updatedDate;
    updatedController.text = _dateText(updatedDate);
    tagsState.value = tags;
    wordsController.text = wordsFormatter.format(words);
    readStatusState.value = readStatus;
    finishedDateState.value = finishedDate;
    ratingState.value = rating;
    reviewController.text = review;
    readChapterState.value = readChapter;
    selectedShelfIdsState.value = selectedShelfIds;
  }

  static String _dateText(DateTime? date) => date?.toIso8601String().substring(0, 10) ?? '';

  static String _plainTextDescription(String? text) =>
      text?.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '') ?? '';
}
