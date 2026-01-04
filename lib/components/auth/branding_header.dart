import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class BrandingHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final double iconSize;
  final CrossAxisAlignment crossAxisAlignment;

  const BrandingHeader({
    super.key,
    this.title,
    this.subtitle,
    this.iconSize = 64,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Container(
          padding: .all(iconSize / 4),
          decoration: BoxDecoration(
            color: context.primaryContainer.withAlpha(50),
            shape: .circle,
          ),
          child: Icon(
            Icons.auto_stories_rounded,
            size: iconSize,
            color: context.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'FicShelf',
          style: context.headlineLarge?.copyWith(
            fontWeight: .bold,
            color: context.onSurface,
            letterSpacing: -1,
          ),
        ),
        if (title != null) ...[
          const SizedBox(height: 8),
          Text(
            title!,
            style: context.headlineSmall?.copyWith(
              fontWeight: .w500,
              color: context.secondary,
            ),
          ),
        ],
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Text(
            subtitle!,
            textAlign: crossAxisAlignment == .center
                ? TextAlign.center
                : TextAlign.start,
            style: context.bodyMedium?.copyWith(
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
