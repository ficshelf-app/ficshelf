import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ErrorCard extends HookWidget {
  final String title;

  const ErrorCard({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: Theme.of(context).brightness == .dark
          ? context.surfaceVariant
          : null,
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Icon(Icons.error_outline, size: 40, color: context.primary),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Text(title, style: context.bodyMedium),
              Text("Error", style: context.titleLarge),
            ],
          ),
        ],
      ).paddingAll(16.0),
    );
  }
}
