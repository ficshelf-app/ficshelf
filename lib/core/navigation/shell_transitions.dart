import 'package:ficshelf/router.gr.dart';
import 'package:material_ui/material_ui.dart';

const _destinationOrder = [
  DashboardRoute.name,
  LibraryRoute.name,
  ShelvesRoute.name,
  MilestonesRoute.name,
  TrashRoute.name,
  SettingsRoute.name,
];

const _slideFraction = 0.2;

final _routeDirections = Expando<int>();
int _pendingDirection = 1;
int _activeDirection = 1;

void prepareShellTransition({required String from, required String to}) {
  final delta = _destinationOrder.indexOf(to) - _destinationOrder.indexOf(from);
  _pendingDirection = delta < 0 ? -1 : 1;
}

Widget shellTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final route = ModalRoute.of(context)!;
  final direction = _routeDirections[route] ??= _consumePendingDirection();

  return PopScope(
    canPop: !ShellCoverScope.isCovered(context),
    child: _SlideFade(
      animation: secondaryAnimation,
      enterOffset: Offset(-_activeDirection * _slideFraction, 0),
      exitOffset: const Offset(-_slideFraction, 0),
      isPrimary: false,
      child: _SlideFade(
        animation: animation,
        enterOffset: Offset(direction * _slideFraction, 0),
        exitOffset: const Offset(_slideFraction, 0),
        isPrimary: true,
        child: child,
      ),
    ),
  );
}

class ShellCoverScope extends InheritedWidget {
  const ShellCoverScope({required this.covered, required super.child, super.key});

  final bool covered;

  static bool isCovered(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellCoverScope>()?.covered ?? false;

  @override
  bool updateShouldNotify(ShellCoverScope oldWidget) => covered != oldWidget.covered;
}

int _consumePendingDirection() {
  _activeDirection = _pendingDirection;
  _pendingDirection = 1;
  return _activeDirection;
}

class _SlideFade extends StatelessWidget {
  const _SlideFade({
    required this.animation,
    required this.enterOffset,
    required this.exitOffset,
    required this.isPrimary,
    required this.child,
  });

  final Animation<double> animation;
  final Offset enterOffset;
  final Offset exitOffset;
  final bool isPrimary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final popping =
            animation.status == AnimationStatus.reverse ||
            Navigator.of(context).userGestureInProgress;
        final progress = Curves.easeInOutCubic.transform(animation.value);
        final displacement = isPrimary ? 1 - progress : progress;
        return Opacity(
          opacity: isPrimary ? progress : 1 - progress,
          child: FractionalTranslation(
            translation: (popping ? exitOffset : enterOffset) * displacement,
            child: child,
          ),
        );
      },
    );
  }
}
