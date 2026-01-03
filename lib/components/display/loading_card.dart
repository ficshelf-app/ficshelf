import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class LoadingCard extends HookWidget {
  final String title;
  final IconData icon;

  const LoadingCard({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: .zero,
      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(
                title,
                style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
              ),
              Icon(icon, size: 16, color: context.onSurfaceVariant.withAlpha(150)),
            ],
          ),
          const SizedBox(height: 4),
          const CustomShimmer(height: 24, width: 80),
          const SizedBox(height: 4),
          const CustomShimmer(height: 12, width: 120),
        ],
      ).paddingAll(16.0),
    );
  }
}
