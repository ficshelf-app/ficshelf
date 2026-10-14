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
      offset: Offset(-_activeDirection * _slideFraction, 0),
      reverse: true,
      child: _SlideFade(
        animation: animation,
        offset: Offset(direction * _slideFraction, 0),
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

Widget shellPredictiveBackTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) => const PredictiveBackPageTransitionsBuilder().buildTransitions(
  ModalRoute.of(context)! as PageRoute<dynamic>,
  context,
  animation,
  secondaryAnimation,
  child,
);

int _consumePendingDirection() {
  _activeDirection = _pendingDirection;
  _pendingDirection = 1;
  return _activeDirection;
}

class _SlideFade extends StatelessWidget {
  const _SlideFade({
    required this.animation,
    required this.offset,
    required this.child,
    this.reverse = false,
  });

  final Animation<double> animation;
  final Offset offset;
  final bool reverse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curve = CurveTween(curve: Curves.easeInOutCubic);
    final slide = reverse
        ? Tween(begin: Offset.zero, end: offset)
        : Tween(begin: offset, end: Offset.zero);
    final fade = reverse ? Tween(begin: 1.0, end: 0.0) : Tween(begin: 0.0, end: 1.0);
    return FadeTransition(
      opacity: fade.chain(curve).animate(animation),
      child: SlideTransition(position: slide.chain(curve).animate(animation), child: child),
    );
  }
}
