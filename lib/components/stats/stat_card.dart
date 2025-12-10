import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class StatCard extends HookWidget {
  final String title;
  final int value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: Theme.of(context).brightness == .dark ? context.surfaceVariant : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Icon(icon, size: 40, color: context.secondary),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Text(title, style: context.bodyMedium),
              Text(
                NumberFormat.decimalPattern().format(value),
                style: context.titleLarge,
              ),
            ],
          ),
        ],
      ).paddingAll(16.0),
    );
  }
}
