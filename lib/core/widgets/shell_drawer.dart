import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/widgets/shell_rail.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShellDrawerScope extends InheritedWidget {
  const new({required this.openDrawer, required super.child, super.key});

  final VoidCallback openDrawer;

  static ShellDrawerScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellDrawerScope>();

  static void open(BuildContext context) {
    final scope = maybeOf(context);
    if (scope != null) {
      scope.openDrawer();
    }
  }

  @override
  bool updateShouldNotify(ShellDrawerScope oldWidget) => openDrawer != oldWidget.openDrawer;
}

Widget? shellDrawerLeading(BuildContext context) =>
    showsRail(context) ? null : const ShellDrawerButton();

class ShellDrawerButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    if (showsRail(context)) return const SizedBox.shrink();
    return M3EIconButton(
      icon: const Icon(M3EIcons.menu),
      tooltip: 'Navigation menu',
      onPressed: () => ShellDrawerScope.open(context),
      variant: .standard,
    );
  }
}

class ShellDrawer extends StatelessWidget {
  const new({required this.onLucky, super.key});

  final VoidCallback onLucky;

  Future<void> _leaveDrawer(BuildContext context, Future<void> Function() run) async {
    Navigator.of(context).pop();
    await Future<void>.delayed(.zero);
    if (context.mounted) {
      await run();
    }
  }

  void _goTo(BuildContext context, ShellDestination destination) {
    final router = context.router;
    _leaveDrawer(context, () async => router.goToShellDestination(destination.route()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final sheetTheme = theme.sideSheetTheme;
    final scheme = theme.colorScheme;

    return Container(
      width: sheetTheme.width,
      height: double.infinity,
      decoration: BoxDecoration(color: sheetTheme.containerColor(scheme, .modal)),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  M3EIconButton(
                    icon: const Icon(M3EIcons.menu),
                    tooltip: 'Close menu',
                    onPressed: () => Navigator.of(context).maybePop(),
                    variant: .standard,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'FicShelf',
                      style: sheetTheme.headlineStyle(theme.typeScale, scheme),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ShellRail(
                inDrawer: true,
                onSelect: (destination) => _goTo(context, destination),
                onLucky: () => _leaveDrawer(context, () async => onLucky()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
