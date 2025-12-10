import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class LoadingCard extends HookWidget {
  final String title;
  final IconData icon;

  const LoadingCard({super.key, required this.title, required this.icon});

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
          Icon(icon, size: 40, color: context.primary),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Text(title, style: context.bodyMedium),
              const CustomShimmer(height: 30, width: 60),
            ],
          ),
        ],
      ).paddingAll(16.0),
    );
  }
}
