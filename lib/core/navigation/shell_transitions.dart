import 'package:ficshelf/router.gr.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _destinationOrder = [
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
  const new({required this.covered, required super.child, super.key});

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

class _SlideFade extends StatefulWidget {
  const new({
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
  State<_SlideFade> createState() => _SlideFadeState();
}

class _SlideFadeState extends State<_SlideFade> {
  double? _valueAtGestureRelease;

  double _effectiveValue(bool gestureInProgress) {
    final animation = widget.animation;
    final status = animation.status;
    final committed = status == AnimationStatus.reverse;
    if (gestureInProgress && !committed) return _valueAtGestureRelease = animation.value;
    if (committed && _valueAtGestureRelease != null) {
      return _valueAtGestureRelease! * animation.value;
    }
    if (!gestureInProgress && !committed) _valueAtGestureRelease = null;
    return animation.value;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (context, child) {
        final gestureInProgress = Navigator.of(context).userGestureInProgress;
        final popping = gestureInProgress || widget.animation.status == AnimationStatus.reverse;
        final effective = _effectiveValue(gestureInProgress);
        final progress = Curves.easeInOutCubic.transform(effective);
        final displacement = widget.isPrimary ? 1 - progress : progress;
        return Opacity(
          opacity: widget.isPrimary ? progress : 1 - progress,
          child: FractionalTranslation(
            translation: (popping ? widget.exitOffset : widget.enterOffset) * displacement,
            child: child,
          ),
        );
      },
    );
  }
}

Widget slideUpTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return SlideTransition(
    position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
    child: child,
  );
}
