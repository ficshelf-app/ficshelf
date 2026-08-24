import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';

class AppNotificationAction {
  final String label;
  final FutureOr<void> Function() onPressed;

  const AppNotificationAction({required this.label, required this.onPressed});
}

class AppNotifications {
  static void showSuccess(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      icon: Icons.check_circle_outline,
      color: context.primary,
      backgroundColor: context.primaryContainer.alphaPercent(90),
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      icon: Icons.error_outline,
      color: context.error,
      backgroundColor: context.errorContainer.alphaPercent(90),
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      icon: Icons.info_outline,
      color: context.secondary,
      backgroundColor: context.secondaryContainer.alphaPercent(90),
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color color,
    required Color backgroundColor,
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final hasActions = primaryAction != null || secondaryAction != null || tertiaryAction != null;
    final resolvedPrimaryAction = primaryAction;
    final resolvedSecondaryAction = secondaryAction;
    final resolvedTertiaryAction = tertiaryAction;
    final primaryForegroundColor = ThemeData.estimateBrightnessForColor(color) == .dark
        ? Colors.white
        : Colors.black;

    Future<void> runAction(AppNotificationAction action) async {
      messenger.hideCurrentSnackBar();
      await Future.sync(action.onPressed);
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: color,
                  size: 24,
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn(),
                const SizedBox(width: 12),
                Text(
                  message,
                  style: context.bodyMedium?.copyWith(
                    color: color.alphaPercent(90),
                    fontWeight: .w500,
                  ),
                  maxLines: hasActions ? 3 : 2,
                  overflow: .ellipsis,
                ).expanded(),
              ],
            ),
            if (hasActions) ...[
              const SizedBox(height: 12),
              if (resolvedTertiaryAction != null) ...[
                SizedBox(
                  width: .infinity,
                  child: OutlinedButton(
                    onPressed: () async => runAction(resolvedTertiaryAction),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: color,
                      side: BorderSide(color: color.alphaPercent(30)),
                      minimumSize: const Size(0, 44),
                      padding: const .symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                    ),
                    child: Text(resolvedTertiaryAction.label),
                  ),
                ),
                if (resolvedPrimaryAction != null || resolvedSecondaryAction != null)
                  const SizedBox(height: AppSpacing.xs),
              ],
              if (resolvedPrimaryAction != null || resolvedSecondaryAction != null)
                Row(
                  children: [
                    if (resolvedSecondaryAction != null)
                      Expanded(
                        child: TextButton(
                          onPressed: () async => runAction(resolvedSecondaryAction),
                          style: TextButton.styleFrom(
                            foregroundColor: color,
                            backgroundColor: color.alphaPercent(10),
                            minimumSize: const Size(0, 44),
                            padding: const .symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                          ),
                          child: Text(resolvedSecondaryAction.label),
                        ),
                      ),
                    if (resolvedSecondaryAction != null && resolvedPrimaryAction != null)
                      const SizedBox(width: AppSpacing.sm),
                    if (resolvedPrimaryAction != null)
                      Expanded(
                        child: FilledButton(
                          onPressed: () async => runAction(resolvedPrimaryAction),
                          style: FilledButton.styleFrom(
                            backgroundColor: color,
                            foregroundColor: primaryForegroundColor,
                            minimumSize: const Size(0, 44),
                            padding: const .symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                          ),
                          child: Text(resolvedPrimaryAction.label),
                        ),
                      ),
                  ],
                ),
            ],
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: .floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: .circular(16),
          side: BorderSide(color: color.alphaPercent(20)),
        ),
        margin: const .only(left: AppSpacing.lg, right: AppSpacing.lg, bottom: AppSpacing.sm),
        duration: persist ? const Duration(days: 1) : Duration(seconds: hasActions ? 8 : 4),
      ),
    );
  }
}
