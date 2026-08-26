import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// A snackbar action: label + optional async callback.
class AppNotificationAction {
  final String label;
  final FutureOr<void> Function() onPressed;

  const AppNotificationAction({required this.label, required this.onPressed});
}

/// The tone of an [AppSnackbar].
enum AppSnackbarKind { success, error, info }

/// Overlay-anchored M3E snackbar: anchored to the viewport (not any
/// Scaffold), keyboard-aware, with optional icon + up to three actions.
abstract final class AppSnackbar {
  static OverlayEntry? _current;

  static void show(
    BuildContext context, {
    required String message,
    AppSnackbarKind kind = AppSnackbarKind.info,
    List<AppNotificationAction> actions = const <AppNotificationAction>[],
    bool persist = false,
  }) {
    _current?.remove();
    _current = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (entryContext) {
        return AppSnackbarHost(
          entry: entry,
          message: message,
          kind: kind,
          actions: actions,
          persist: persist,
          onClosed: () {
            if (identical(_current, entry)) {
              _current = null;
            }
          },
        );
      },
    );
    _current = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  static void hide() {
    final current = _current;
    _current = null;
    current?.remove();
  }
}

/// Animates the bar in from the bottom, holds, removes [entry].
class AppSnackbarHost extends StatefulWidget {
  final OverlayEntry entry;
  final String message;
  final AppSnackbarKind kind;
  final List<AppNotificationAction> actions;
  final bool persist;
  final VoidCallback onClosed;

  const AppSnackbarHost({
    super.key,
    required this.entry,
    required this.message,
    required this.kind,
    required this.actions,
    required this.persist,
    required this.onClosed,
  });

  @override
  State<AppSnackbarHost> createState() => AppSnackbarHostState();
}

class AppSnackbarHostState extends State<AppSnackbarHost> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _offset;
  Timer? _timer;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: M3EMotion.medium2,
      reverseDuration: M3EMotion.short4,
    );
    _offset = Tween<Offset>(
      begin: const Offset(0, 1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: M3EMotion.emphasized));
    _controller.forward();

    if (!widget.persist) {
      final hasActions = widget.actions.isNotEmpty;
      _timer = Timer(
        hasActions ? const Duration(seconds: 8) : const Duration(seconds: 4),
        _dismiss,
      );
    }
  }

  @override
  void dispose() {
    if (_timer != null) _timer!.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _removeEntry() {
    if (_removed) return;
    _removed = true;
    widget.entry.remove();
  }

  Future<void> _dismiss() async {
    if (!mounted || _removed) return;
    await _controller.reverse();
    widget.onClosed();
    _removeEntry();
  }

  Future<void> _runAction(AppNotificationAction action) async {
    widget.onClosed();
    _removeEntry();
    await Future.sync(action.onPressed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final snackTheme = theme.snackBarTheme;
    final scheme = theme.colorScheme;
    final toneColor = switch (widget.kind) {
      AppSnackbarKind.success => scheme.primary,
      AppSnackbarKind.error => scheme.error,
      AppSnackbarKind.info => scheme.secondary,
    };
    final toneIcon = switch (widget.kind) {
      AppSnackbarKind.success => Icons.check_circle_outline,
      AppSnackbarKind.error => Icons.error_outline,
      AppSnackbarKind.info => Icons.info_outline,
    };
    final onToneColor = ThemeData.estimateBrightnessForColor(toneColor) == .dark
        ? Colors.white
        : Colors.black;

    final message = widget.message;
    final secondary = widget.actions.length > 1 ? widget.actions[1] : null;
    final primary = widget.actions.isNotEmpty ? widget.actions.first : null;
    final tertiary = widget.actions.length > 2 ? widget.actions[2] : null;

    return Positioned(
      left: snackTheme.overlayHorizontalInset + M3ESafeArea.leftOf(context),
      right: snackTheme.overlayHorizontalInset + M3ESafeArea.rightOf(context),
      bottom: snackTheme.overlayBottomInset + M3ESafeArea.overlayBottomOf(context),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SlideTransition(
          position: _offset,
          child: Container(
            constraints: BoxConstraints(
              minHeight: snackTheme.minHeight,
              maxWidth: snackTheme.maxWidth,
            ),
            padding: snackTheme.contentPadding,
            decoration: BoxDecoration(
              color: snackTheme.containerColor(scheme),
              borderRadius: snackTheme.borderRadius,
              boxShadow: M3EElevation.shadows(snackTheme.elevation, shadowColor: scheme.shadow),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(toneIcon, color: toneColor, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: tertiary != null ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: snackTheme.messageStyle(theme.typeScale, scheme),
                      ),
                    ),
                  ],
                ),
                if (primary != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      if (secondary != null) ...[
                        Expanded(
                          child: _ActionTappable(
                            label: secondary.label,
                            onPressed: () => _runAction(secondary),
                            foregroundColor: toneColor,
                            backgroundColor: toneColor.alphaPercent(10),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: _ActionTappable(
                          label: primary.label,
                          onPressed: () => _runAction(primary),
                          foregroundColor: onToneColor,
                          backgroundColor: toneColor,
                        ),
                      ),
                    ],
                  ),
                ],
                if (tertiary != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _ActionTappable(
                    label: tertiary.label,
                    onPressed: () => _runAction(tertiary),
                    foregroundColor: toneColor,
                    backgroundColor: toneColor.alphaPercent(12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTappable extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final Color foregroundColor;
  final Color backgroundColor;

  const _ActionTappable({
    required this.label,
    required this.onPressed,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    return M3ETappable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (context, state) {
        return Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: M3EShapes.radiusExtraSmall,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typeScale.labelLarge.copyWith(color: foregroundColor),
            ),
          ),
        );
      },
    );
  }
}
