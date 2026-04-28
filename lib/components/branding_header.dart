import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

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
    this.crossAxisAlignment = .center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Container(
              padding: .all(iconSize / 4),
              decoration: BoxDecoration(
                color: context.primaryContainer.alphaPercent(20),
                shape: .circle,
              ),
              child: Icon(Icons.auto_stories_rounded, size: iconSize, color: context.primary),
            )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .moveY(begin: -2, end: 2, duration: 2.seconds, curve: Curves.easeInOut)
            .animate()
            .fadeIn(duration: 600.ms)
            .scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack),
        const SizedBox(height: 16),
        Text(
              'FicShelf',
              style: context.headlineLarge?.copyWith(
                fontWeight: .bold,
                color: context.onSurface,
                letterSpacing: -1,
              ),
            )
            .animate()
            .fadeIn(delay: 200.ms, duration: 600.ms)
            .slideX(begin: 0.1, curve: Curves.easeOut),
        if (title != null) ...[
          const SizedBox(height: 8),
          Text(
                title!,
                style: context.headlineSmall?.copyWith(fontWeight: .w500, color: context.secondary),
              )
              .animate()
              .fadeIn(delay: 400.ms, duration: 600.ms)
              .slideX(begin: 0.1, curve: Curves.easeOut),
        ],
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Text(
            subtitle!,
            textAlign: crossAxisAlignment == .center ? .center : .start,
            style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
          ).animate().fadeIn(delay: 600.ms, duration: 600.ms),
        ],
      ],
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: BrandingHeader)
Widget buildBrandingHeaderUseCase(BuildContext context) {
  return const BrandingHeader(
    title: 'Welcome back',
    subtitle: 'Track your reading journey',
  );
}

