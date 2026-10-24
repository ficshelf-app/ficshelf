import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

@singleton
class ErrorReporter {
  void handle(dynamic error, StackTrace? stackTrace, {BuildContext? context, String? message}) {
    log(error, stackTrace);

    if (context != null && context.mounted) {
      notify(context, message ?? error.toString());
    }
  }

  void notify(BuildContext context, String message) {
    AppNotifications.showError(context, message);
  }

  void log(dynamic error, StackTrace? stackTrace) {
    debugPrint('Error: $error');
    if (stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace, label: error.toString());
    }
  }
}
