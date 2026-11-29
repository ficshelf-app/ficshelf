import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

extension AuthEntrance on Widget {
  Widget authEntrance({required bool enabled, required Duration delay, bool slide = true}) {
    if (!enabled) return this;

    final faded = animate().fadeIn(delay: delay, duration: 600.ms);
    return slide ? faded.slideY(begin: 0.1, curve: Curves.easeOut) : faded;
  }
}

class AuthErrorText extends StatelessWidget {
  const new({required this.message, super.key});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();

    final theme = M3ETheme.of(context);
    return Text(
      text,
      style: theme.typeScale.bodyMedium.copyWith(color: theme.colorScheme.error),
      textAlign: .center,
    ).paddingOnly(bottom: AppSpacing.lg);
  }
}

class AuthSubmitButton extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.isSubmitting,
    required this.onPressed,
    super.key,
    this.animate = false,
  });
  final String label;
  final IconData icon;
  final bool isSubmitting;
  final VoidCallback onPressed;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return M3EButton.icon(
      size: M3EButtonSize.md,
      onPressed: isSubmitting ? null : onPressed,
      icon: BusyIcon(busy: isSubmitting, icon: Icon(icon)),
      label: Text(label),
    ).authEntrance(enabled: animate, delay: 700.ms);
  }
}

class AuthOfflineButton extends StatelessWidget {
  const new({required this.isSubmitting, required this.onPressed, super.key, this.animate = false});
  final bool isSubmitting;
  final VoidCallback onPressed;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return M3EButton.icon(
      style: M3EButtonStyle.text,
      onPressed: isSubmitting ? null : onPressed,
      icon: const Icon(M3EIcons.wifi_off),
      label: const Text('Use offline account'),
    ).authEntrance(enabled: animate, delay: 800.ms, slide: false);
  }
}

class AuthRouteLink extends StatelessWidget {
  const new({
    required this.prompt,
    required this.label,
    required this.onPressed,
    super.key,
    this.animate = false,
  });
  final String prompt;
  final String label;
  final VoidCallback onPressed;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    return Row(
      mainAxisAlignment: .center,
      children: [
        Text(prompt, style: theme.typeScale.bodyMedium),
        M3EButton(
          style: M3EButtonStyle.text,
          size: M3EButtonSize.xs,
          onPressed: onPressed,
          child: Text(label),
        ),
      ],
    ).authEntrance(enabled: animate, delay: 1.seconds, slide: false);
  }
}
