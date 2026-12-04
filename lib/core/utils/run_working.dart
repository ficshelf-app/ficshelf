import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> runWorking(
  BuildContext context,
  ValueNotifier<bool> busy,
  Future<void> Function() work, {
  String? errorMessage,
}) async {
  busy.value = true;
  try {
    await work();
    return true;
  } catch (e, stackTrace) {
    getIt<ErrorReporter>().handle(
      e,
      stackTrace,
      context: context.mounted ? context : null,
      message: errorMessage,
    );
    return false;
  } finally {
    if (context.mounted) busy.value = false;
  }
}
