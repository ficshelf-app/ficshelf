import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/navigation/fic_pane_scope.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

String downloadCoverHeroTag(String ficId) => 'download-cover-$ficId';

Widget buildDownloadCoverHero({required String ficId, required Widget child, bool enabled = true}) {
  return HeroMode(
    enabled: enabled,
    child: Hero(
      tag: downloadCoverHeroTag(ficId),
      flightShuttleBuilder: _coverFlightShuttle,
      child: child,
    ),
  );
}

Widget _coverFlightShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final fromHero = fromHeroContext.widget as Hero;
  final toHero = toHeroContext.widget as Hero;
  final shuttle = direction == .push ? fromHero.child : toHero.child;
  return FittedBox(child: shuttle);
}

abstract final class _CoverFlightCoordinator {
  static final ValueNotifier<String?> hiddenFicId = ValueNotifier<String?>(null);
  static final Map<String, BuildContext> _targets = {};
  static VoidCallback? _activeCancel;

  static void registerTarget(String ficId, BuildContext context) {
    _targets[ficId] = context;
  }

  static void unregisterTarget(String ficId, BuildContext context) {
    if (_targets[ficId] == context) {
      _targets.remove(ficId);
    }
  }

  static Rect? measureTarget(String ficId) => _measureGlobalRect(_targets[ficId]);

  static void cancelActive() {
    _activeCancel?.call();
  }
}

class CoverFlightTarget extends StatefulWidget {
  const new({required this.ficId, required this.child, super.key});

  final String ficId;
  final Widget child;

  @override
  State<CoverFlightTarget> createState() => _CoverFlightTargetState();
}

class _CoverFlightTargetState extends State<CoverFlightTarget> {
  @override
  void initState() {
    super.initState();
    _CoverFlightCoordinator.registerTarget(widget.ficId, context);
  }

  @override
  void didUpdateWidget(covariant CoverFlightTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ficId != widget.ficId) {
      _CoverFlightCoordinator.unregisterTarget(oldWidget.ficId, context);
    }
    _CoverFlightCoordinator.registerTarget(widget.ficId, context);
  }

  @override
  void dispose() {
    _CoverFlightCoordinator.unregisterTarget(widget.ficId, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _CoverFlightCoordinator.hiddenFicId,
      child: widget.child,
      builder: (context, hiddenId, child) =>
          Opacity(opacity: hiddenId == widget.ficId ? 0 : 1, child: child),
    );
  }
}

void pushDetailsWithCover(
  BuildContext context, {
  required Fic fic,
  GlobalKey? coverKey,
  bool navigate = false,
}) {
  if (context.getInheritedWidgetOfExactType<FicPaneScope>() case final pane?) {
    pane.onSelect(fic);
    return;
  }
  void openRoute() {
    final route = DetailsRoute(ficId: fic.id, initialFic: fic);
    if (navigate) {
      unawaited(context.router.navigate(route));
    } else {
      unawaited(context.router.push(route));
    }
  }

  startCoverFlight(context, fic: fic, coverKey: coverKey, onOpenRoute: openRoute);
}

void startCoverFlight(
  BuildContext context, {
  required Fic fic,
  required VoidCallback onOpenRoute,
  GlobalKey? coverKey,
}) {
  if (MediaQuery.disableAnimationsOf(context)) {
    onOpenRoute();
    return;
  }

  final sourceRect = _measureGlobalRect(coverKey?.currentContext);
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (sourceRect == null || overlay == null) {
    onOpenRoute();
    return;
  }

  _CoverFlightCoordinator.cancelActive();
  _CoverFlightCoordinator.hiddenFicId.value = fic.id;

  late final OverlayEntry entry;
  var disposed = false;

  void cleanup() {
    if (disposed) return;
    disposed = true;
    if (_CoverFlightCoordinator.hiddenFicId.value == fic.id) {
      _CoverFlightCoordinator.hiddenFicId.value = null;
    }
    if (_CoverFlightCoordinator._activeCancel == cleanup) {
      _CoverFlightCoordinator._activeCancel = null;
    }
    entry.remove();
  }

  _CoverFlightCoordinator._activeCancel = cleanup;
  entry = OverlayEntry(
    builder: (context) =>
        _CoverFlightOverlay(fic: fic, sourceRect: sourceRect, onComplete: cleanup),
  );
  overlay.insert(entry);
  onOpenRoute();
}

Rect? _measureGlobalRect(BuildContext? context) {
  if (context == null || !context.mounted) return null;
  final renderObject = context.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize) return null;
  final size = renderObject.size;
  if (size.isEmpty) return null;
  return renderObject.localToGlobal(Offset.zero) & size;
}

class _CoverFlightOverlay extends StatefulWidget {
  const new({required this.fic, required this.sourceRect, required this.onComplete});

  final Fic fic;
  final Rect sourceRect;
  final VoidCallback onComplete;

  @override
  State<_CoverFlightOverlay> createState() => _CoverFlightOverlayState();
}

class _CoverFlightOverlayState extends State<_CoverFlightOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  Timer? _timeout;
  Rect? _lastTargetRect;
  var _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 336));
    _animation = CurvedAnimation(parent: _controller, curve: M3EMotion.emphasized);
    _timeout = Timer(const Duration(milliseconds: 180), () {
      if (!_started && mounted) widget.onComplete();
    });
    _awaitTarget(0);
  }

  void _awaitTarget(int attempt) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _started) return;
      final measured = _CoverFlightCoordinator.measureTarget(widget.fic.id);
      if (measured != null) {
        _started = true;
        _timeout?.cancel();
        _lastTargetRect = measured;
        _controller.forward().whenComplete(() {
          if (mounted) widget.onComplete();
        });
        return;
      }
      if (attempt < 10) {
        _awaitTarget(attempt + 1);
      } else {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final liveTarget = _started ? _CoverFlightCoordinator.measureTarget(widget.fic.id) : null;
        if (_started && liveTarget == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onComplete();
          });
        } else if (liveTarget != null) {
          _lastTargetRect = liveTarget;
        }

        final target = _lastTargetRect ?? widget.sourceRect;
        final t = _animation.value;
        final rect = Rect.lerp(widget.sourceRect, target, t) ?? target;
        final radius = lerpDouble(
          FicCover.radiusFor(widget.sourceRect.width),
          FicCover.radiusFor(target.width),
          t,
        )!;

        return Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: .circular(radius),
              child: FittedBox(fit: .fill, child: child),
            ),
          ),
        );
      },
      child: FicCover(fic: widget.fic, width: 144),
    );
  }
}
