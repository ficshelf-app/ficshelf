import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

@singleton
class ErrorReporter {
  void handle(dynamic error, StackTrace? stackTrace, {BuildContext? context, String? message}) {
    log(error, stackTrace);

    if (context != null && context.mounted) {
      AppNotifications.showError(context, message ?? userMessage(error));
    }
  }

  void log(dynamic error, StackTrace? stackTrace) {
    debugPrint('Error: $error');
    if (stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace, label: error.toString());
    }
  }
}
