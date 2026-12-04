import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/meta.dart';

extension MetaFicsCompanion on Meta {
  FicsCompanion toFicsCompanion() {
    final plainDescription = plainTextDescription(description);
    return FicsCompanion(
      title: Value(title),
      author: Value(author),
      words: Value(words),
      source: Value(source.isEmpty ? null : source),
      description: Value(plainDescription.isEmpty ? null : plainDescription),
      chapters: Value(chapters ?? 1),
      status: Value(.fromValue(status)),
      createdAt: Value(created),
      updatedAt: Value(updated),
      tags: Value(jsonEncode(tags)),
      pairings: Value(jsonEncode(pairings)),
    );
  }
}

String plainTextDescription(String? text) => text == null ? '' : plainText(text);
