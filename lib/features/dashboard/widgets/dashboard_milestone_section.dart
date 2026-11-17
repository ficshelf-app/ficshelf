import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_banner.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const Curve _emphasized = Curves.easeInOutCubicEmphasized;
const _throwDuration = Duration(milliseconds: 300);
const _snapBackDuration = Duration(milliseconds: 250);
const _layerFan = 10.0;
const _layerShrink = 0.06;
const _layerTilt = 0.006;
const _throwTilt = 0.14;
const _throwTravel = 1.1;
const _flingVelocity = 700.0;
const _maxVisibleLayers = 2;

class DashboardMilestoneSection extends StatefulWidget {
  const new({
    required this.milestones,
    required this.onDismiss,
    required this.onDismissAll,
    super.key,
  });
  final List<Milestone> milestones;
  final void Function(String id) onDismiss;
  final VoidCallback onDismissAll;

  @override
  State<DashboardMilestoneSection> createState() => _DashboardMilestoneSectionState();
}

class _DashboardMilestoneSectionState extends State<DashboardMilestoneSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController progress = AnimationController(vsync: this);
  bool dismissing = false;

  @override
  void didUpdateWidget(DashboardMilestoneSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.milestones.firstOrNull?.id != widget.milestones.firstOrNull?.id) {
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
    final id = widget.milestones.first.id;
    throwOut(() => widget.onDismiss(id));
  }

  void dismissAll() => throwOut(widget.onDismissAll);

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
    final queue = widget.milestones;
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
                          milestone: queue[i],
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
                          child: MilestoneBanner(milestone: queue.first, onDismiss: dismissFront),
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
  const new({required this.milestone, required this.index, required this.progress, super.key});
  final Milestone milestone;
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
                      child: MilestoneBanner(milestone: milestone, onDismiss: () {}),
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
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$count milestones',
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
