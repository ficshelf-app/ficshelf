import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _slideDuration = Duration(seconds: 7);

class WrappedPlayer extends HookWidget {
  const new({required this.slides, required this.onClose, super.key});

  final List<WrappedSlide> slides;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final index = useState(0);
    final paused = useState(false);
    final held = useState(false);
    final progress = useAnimationController(duration: _slideDuration);
    final screenReader = MediaQuery.accessibleNavigationOf(context);
    final last = slides.length - 1;

    void goTo(int target) {
      final clamped = target.clamp(0, last);
      if (clamped == index.value) return;
      progress.value = 0;
      index.value = clamped;
    }

    useEffect(() {
      void advance(AnimationStatus status) {
        if (status == .completed && index.value < last) goTo(index.value + 1);
      }

      progress.addStatusListener(advance);
      return () => progress.removeStatusListener(advance);
    }, [progress, last]);

    final running = !paused.value && !held.value && !screenReader;
    useEffect(() {
      running ? progress.forward() : progress.stop();
      return null;
    }, [running, index.value]);

    final slide = slides[index.value];
    final palette = slide.palette;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => goTo(index.value + 1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => goTo(index.value - 1),
          const SingleActivator(LogicalKeyboardKey.space): () => paused.value = !paused.value,
          const SingleActivator(LogicalKeyboardKey.escape): onClose,
        },
        child: Focus(
          autofocus: true,
          child: AnimatedContainer(
            duration: AppMotion.short,
            color: palette.background,
            child: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => goTo(
                        details.localPosition.dx < constraints.maxWidth / 3
                            ? index.value - 1
                            : index.value + 1,
                      ),
                      onLongPressStart: (_) => held.value = true,
                      onLongPressEnd: (_) => held.value = false,
                      child: AnimatedSwitcher(
                        duration: AppMotion.short,
                        child: Semantics(
                          key: ValueKey(index.value),
                          container: true,
                          label: 'Slide ${index.value + 1} of ${slides.length}',
                          customSemanticsActions: {
                            const CustomSemanticsAction(label: 'Next slide'): () =>
                                goTo(index.value + 1),
                            const CustomSemanticsAction(label: 'Previous slide'): () =>
                                goTo(index.value - 1),
                          },
                          child: DefaultTextStyle.merge(
                            style: TextStyle(color: palette.foreground),
                            child: Padding(
                              padding: .only(top: padding.top + 72, bottom: padding.bottom + 48),
                              child: _FitSlide(child: slide),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: padding.top + AppSpacing.sm,
                  left: AppSpacing.lg,
                  right: AppSpacing.xs,
                  child: Row(
                    spacing: AppSpacing.xs,
                    children: [
                      _ProgressSegments(
                        count: slides.length,
                        current: index.value,
                        progress: progress,
                        palette: palette,
                      ).expanded(),
                      M3EIconButton(
                        icon: Icon(
                          paused.value ? M3EIcons.play_arrow : M3EIcons.pause,
                          color: palette.foreground,
                        ),
                        tooltip: paused.value ? 'Play' : 'Pause',
                        variant: .standard,
                        onPressed: () => paused.value = !paused.value,
                      ),
                      M3EIconButton(
                        icon: Icon(M3EIcons.close, color: palette.foreground),
                        tooltip: 'Close',
                        variant: .standard,
                        onPressed: onClose,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FitSlide extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  static const _minHeight = 640.0;
  static const _maxWidth = 520.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(constraints.maxWidth, _maxWidth);
      if (constraints.maxHeight >= _minHeight) {
        return Center(
          child: SizedBox(width: width, child: child),
        );
      }
      final scale = constraints.maxHeight / _minHeight;
      return FittedBox(
        child: SizedBox(width: width / scale, height: _minHeight, child: child),
      );
    },
  );
}

class _ProgressSegments extends StatelessWidget {
  const new({
    required this.count,
    required this.current,
    required this.progress,
    required this.palette,
  });

  final int count;
  final int current;
  final Animation<double> progress;
  final WrappedPalette palette;

  @override
  Widget build(BuildContext context) {
    final track = palette.isLight
        ? WrappedColors.trackOnLight.alphaPercent(28)
        : WrappedColors.trackOnDark.alphaPercent(40);

    Widget segment(double fill) => ClipRRect(
      borderRadius: .circular(AppRadius.round),
      child: SizedBox(
        height: 3,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track)),
            FractionallySizedBox(
              widthFactor: fill,
              heightFactor: 1,
              child: ColoredBox(color: palette.foreground),
            ),
          ],
        ),
      ),
    );

    return ExcludeSemantics(
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: i == current
                  ? AnimatedBuilder(
                      animation: progress,
                      builder: (context, _) => segment(progress.value),
                    )
                  : segment(i < current ? 1 : 0),
            ),
        ],
      ),
    );
  }
}
