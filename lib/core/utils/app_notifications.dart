import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppNotificationAction {
  const new({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
}

class AppNotifications {
  static final GlobalKey _hostKey = GlobalKey();

  static void showSuccess(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(context, message: message, action: action);
  }

  static void showError(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(
      context,
      message: message,
      action: action,
      tone: .error,
      icon: M3EIcons.error_outline_rounded,
    );
  }

  static void showInfo(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(context, message: message, action: action);
  }

  /// For results that outlive the screen that started them. Needs [AppNotificationsHost].
  static void showGlobal(String message, {AppNotificationAction? action}) {
    final context = _hostKey.currentContext;
    if (context != null) _show(context, message: message, action: action);
  }

  static void _show(
    BuildContext context, {
    required String message,
    AppNotificationAction? action,
    M3ESnackbarTone tone = .standard,
    IconData? icon,
  }) {
    M3ESnackbar.show(
      context,
      message: message,
      actionLabel: action?.label,
      onAction: action?.onPressed,
      tone: tone,
      icon: icon,
    );
  }
}

/// Root overlay above the navigator, so [AppNotifications.showGlobal] has a context to show from.
class AppNotificationsHost extends StatefulWidget {
  const new({required this.child, super.key});
  final Widget child;

  @override
  State<AppNotificationsHost> createState() => _AppNotificationsHostState();
}

class _AppNotificationsHostState extends State<AppNotificationsHost> {
  late final _entry = OverlayEntry(
    builder: (_) => KeyedSubtree(key: AppNotifications._hostKey, child: widget.child),
  );

  @override
  void didUpdateWidget(AppNotificationsHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  void dispose() {
    _entry
      ..remove()
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}
