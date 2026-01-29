import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';

@singleton
class ErrorReporter {
  void handle(dynamic error, StackTrace? stackTrace, {BuildContext? context, String? message}) {
    log(error, stackTrace);

    if (context != null && context.mounted) {
      notify(context, message ?? error.toString());
    }
  }

  void notify(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), behavior: .floating));
  }

  void log(dynamic error, StackTrace? stackTrace) {
    debugPrint("Error: $error");
    if (stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace, label: error.toString());
    }
  }
}

final errorReporter = ErrorReporter();
