import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> saveReadChapter(BuildContext context, Fic fic, int chapter) async {
  try {
    await getIt<FicsDao>().updateReadChapter(fic.id, chapter);
    await HapticFeedback.lightImpact();
  } catch (e, st) {
    if (context.mounted) {
      getIt<ErrorReporter>().handle(
        e,
        st,
        context: context,
        message: "Couldn't update chapter. Try again",
      );
    }
  }
}
