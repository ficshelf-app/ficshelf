import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_banner_card.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const Curve _emphasized = Curves.easeInOutCubicEmphasized;
const Duration _throwDuration = AppMotion.medium;
const Duration _snapBackDuration = AppMotion.medium;
const _layerFan = 10.0;
const _layerShrink = 0.06;
const _layerTilt = 0.006;
const _throwTilt = 0.14;
const _throwTravel = 1.1;
const _flingVelocity = 700.0;
const _maxVisibleLayers = 2;

class DashboardBannerDeck extends StatefulWidget {
  const new({required this.banners, super.key});

  final List<DashboardBannerItem> banners;

  @override
  State<DashboardBannerDeck> createState() => _DashboardBannerDeckState();
}

class _DashboardBannerDeckState extends State<DashboardBannerDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController progress = AnimationController(vsync: this);
  bool dismissing = false;

  @override
  void didUpdateWidget(DashboardBannerDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.firstOrNull?.id != widget.banners.firstOrNull?.id) {
      dismissing = false;
      progress.value = 0;
    }
  }

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  Future<void> throwOut(VoidCallback afterThrow) async {
    if (dismissing) return;
    dismissing = true;
    await progress.animateTo(1, duration: _throwDuration, curve: _emphasized);
    if (mounted) afterThrow();
  }

  void dismissFront() {
    final front = widget.banners.first;
    throwOut(front.onDismiss);
  }

  void dismissAll() => throwOut(() {
    for (final banner in widget.banners) {
      banner.onDismiss();
    }
  });

  void onDragStart(DragStartDetails details) {
    if (!dismissing) progress.stop();
  }

  void onDragUpdate(DragUpdateDetails details) {
    if (!dismissing) progress.value -= details.delta.dx / (context.size!.width * _throwTravel);
  }

  void onDragEnd(DragEndDetails details) {
    if (dismissing) return;
    final flung = (details.primaryVelocity ?? 0) < -_flingVelocity;
    if (flung || progress.value > 0.3) {
      dismissFront();
    } else {
      progress.animateTo(0, duration: _snapBackDuration, curve: _emphasized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final queue = widget.banners;
    return AnimatedSize(
      duration: _throwDuration,
      curve: _emphasized,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      child: queue.isEmpty
          ? const SizedBox(width: double.infinity)
          : Column(
              children: [
                AnimatedPadding(
                  duration: _snapBackDuration,
                  curve: _emphasized,
                  padding: EdgeInsets.only(
                    right: min(queue.length - 1, _maxVisibleLayers) * _layerFan,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = min(queue.length - 1, _maxVisibleLayers + 1); i >= 1; i--)
                        _DeckLayer(
                          key: ValueKey(queue[i].id),
                          banner: queue[i],
                          index: i,
                          progress: progress,
                        ),
                      GestureDetector(
                        key: ValueKey(queue.first.id),
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: onDragStart,
                        onHorizontalDragUpdate: onDragUpdate,
                        onHorizontalDragEnd: onDragEnd,
                        child: AnimatedBuilder(
                          animation: progress,
                          child: DashboardBannerCard(banner: queue.first, onDismiss: dismissFront),
                          builder: (context, banner) => FractionalTranslation(
                            translation: Offset(-_throwTravel * progress.value, 0),
                            child: Transform.rotate(
                              angle: -_throwTilt * progress.value,
                              child: banner,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (queue.length > 1) _DeckFooter(count: queue.length, onDismissAll: dismissAll),
              ],
            ),
    );
  }
}

class _DeckLayer extends StatelessWidget {
  const new({required this.banner, required this.index, required this.progress, super.key});

  final DashboardBannerItem banner;
  final int index;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _snapBackDuration,
      builder: (context, appear, child) => Opacity(opacity: appear, child: child),
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final depth = index - progress.value;
          return Opacity(
            opacity: min(1 - 0.3 * depth, _maxVisibleLayers + 1 - depth).clamp(0, 1),
            child: Transform.translate(
              offset: Offset(depth * _layerFan, 0),
              child: Transform.rotate(
                angle: depth * _layerTilt,
                alignment: Alignment.bottomRight,
                child: Transform.scale(
                  scaleY: 1 - depth * _layerShrink,
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: DashboardBannerCard(banner: banner, onDismiss: () {}),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _DeckFooter extends StatelessWidget {
  const new({required this.count, required this.onDismissAll});

  final int count;
  final VoidCallback onDismissAll;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    return Row(
      crossAxisAlignment: .baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$count notices',
          style: theme.typeScale.labelSmall.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ).paddingOnly(left: AppSpacing.lg).expanded(),
        Theme(
          data: Theme.of(context).copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
          child: M3EButton(
            style: M3EButtonStyle.text,
            size: M3EButtonSize.xs,
            onPressed: onDismissAll,
            child: const Text('Dismiss all'),
          ),
        ).paddingOnly(right: AppSpacing.sm),
      ],
    );
  }
}
