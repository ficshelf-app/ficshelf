import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class StatCard extends HookWidget {
  final String title;
  final String value;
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
        child: Row(
          crossAxisAlignment: .center,
          children: [
            Icon(icon, size: 40, color: context.primary),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: .start,
              mainAxisAlignment: .center,
              children: [
                Text(title, style: context.bodyMedium),
                Text(
                  NumberFormat.decimalPattern().format(
                    int.tryParse(value) ?? 0,
                  ),
                  style: context.titleLarge,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
