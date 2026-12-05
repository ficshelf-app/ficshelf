import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/model/fic_status.dart';

extension FicMetadataCompanion on FicMetadata {
  FicStatus? get ficStatus => switch (status.toLowerCase()) {
    'completed' => .complete,
    'ongoing' => .ongoing,
    _ => null,
  };

  FicsCompanion toFicsCompanion() {
    final plainDescription = plainTextDescription(description);
    return FicsCompanion(
      title: Value(title),
      author: Value(author),
      words: Value(wordCount ?? 0),
      source: Value(source.isEmpty ? null : source),
      description: Value(plainDescription.isEmpty ? null : plainDescription),
      chapters: Value(chapterCount ?? 1),
      status: Value(ficStatus ?? .complete),
      createdAt: Value(DateTime.tryParse(createdDate ?? '')),
      updatedAt: Value(DateTime.tryParse(updatedDate ?? '')),
      tags: Value(jsonEncode(tags)),
      pairings: Value(jsonEncode(pairings)),
      fandoms: Value(jsonEncode(fandoms)),
      characters: Value(jsonEncode(characters)),
    );
  }
}

String plainTextDescription(String? text) => text == null ? '' : plainText(text);
