import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';

class FloatingDock extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final EdgeInsetsGeometry padding;

  const FloatingDock({
    super.key,
    required this.children,
    this.spacing = AppSpacing.md,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: .circular(AppRadius.xl),
        border: Border.all(color: context.outlineVariant.alphaPercent(50)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.alphaPercent(10),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(mainAxisSize: .min, spacing: spacing, children: children),
    ).animate().slideY(begin: 1, duration: 600.ms, curve: Curves.easeOutBack).fadeIn();
  }
}

class FloatingDockButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? glowColor;

  const FloatingDockButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? context.primary;
    final effectiveGlowColor = glowColor ?? effectiveColor.alphaPercent(40);

    return Container(
      decoration: BoxDecoration(
        borderRadius: .circular(AppRadius.md),
        boxShadow: onPressed == null
            ? []
            : [BoxShadow(color: effectiveGlowColor, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: effectiveColor,
          foregroundColor: effectiveColor == context.primary ? context.onPrimary : context.onError,
          disabledBackgroundColor: context.onSurface.alphaPercent(12),
          disabledForegroundColor: context.onSurface.alphaPercent(38),
          padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: .bold)),
      ),
    );
  }
}
