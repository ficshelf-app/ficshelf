import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/domain/reading_actions.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/button_colors.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:ficshelf/core/widgets/domain/chapter_count.dart';
import 'package:ficshelf/core/widgets/domain/chapter_step_buttons.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:ficshelf/injector.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class QuickTriageActions {
  const new({this.onManageShelves, this.onDownload, this.onEdit, this.onMoveToTrash});

  final Future<void> Function(Fic fic, List<Shelf> shelves)? onManageShelves;
  final ValueChanged<Fic>? onDownload;
  final ValueChanged<Fic>? onEdit;
  final ValueChanged<Fic>? onMoveToTrash;

  bool get isEmpty =>
      onManageShelves == null && onDownload == null && onEdit == null && onMoveToTrash == null;
}

Future<void> showLibraryQuickTriage(
  BuildContext context, {
  required Fic fic,
  RefreshUpdate? update,
  GlobalKey? sourceKey,
  VoidCallback? onOpenDetails,
  QuickTriageActions actions = const QuickTriageActions(),
  bool showQuickControls = true,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final sourceRect = _measureGlobalRect(sourceKey?.currentContext);

  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: disableAnimations ? .zero : AppMotion.medium,
      reverseTransitionDuration: disableAnimations ? .zero : AppMotion.medium,
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionsBuilder: (routeContext, animation, _, _) => _LibraryQuickTriageOverlay(
        callerContext: context,
        animation: animation,
        disableAnimations: disableAnimations,
        sourceRect: sourceRect,
        fic: fic,
        update: update,
        onOpenDetails: onOpenDetails,
        actions: actions,
        showQuickControls: showQuickControls,
      ),
    ),
  );
}

Rect? _measureGlobalRect(BuildContext? context) {
  if (context == null || !context.mounted) return null;
  final renderObject = context.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize || renderObject.size.isEmpty) {
    return null;
  }
  return renderObject.localToGlobal(Offset.zero) & renderObject.size;
}

class _LibraryQuickTriageOverlay extends StatefulWidget {
  const new({
    required this.callerContext,
    required this.animation,
    required this.disableAnimations,
    required this.sourceRect,
    required this.fic,
    required this.update,
    required this.onOpenDetails,
    required this.actions,
    required this.showQuickControls,
  });

  final BuildContext callerContext;
  final Animation<double> animation;
  final bool disableAnimations;
  final Rect? sourceRect;
  final Fic fic;
  final RefreshUpdate? update;
  final VoidCallback? onOpenDetails;
  final QuickTriageActions actions;
  final bool showQuickControls;

  @override
  State<_LibraryQuickTriageOverlay> createState() => _LibraryQuickTriageOverlayState();
}

class _LibraryQuickTriageOverlayState extends State<_LibraryQuickTriageOverlay>
    with SingleTickerProviderStateMixin {
  static const double _maxCardWidth = 420;
  static const double _dismissDragThreshold = 72;
  static const double _dismissVelocityThreshold = 500;
  static const double _maxUpwardDrag = -12;

  late final AnimationController _dragResetController;
  late CurvedAnimation _entranceCurve;
  late CurvedAnimation _exitCurve;
  late CurvedAnimation _dockOpacity;
  late Animation<Offset> _dockSlide;

  Stream<Fic?>? _ficStream;
  Stream<List<Shelf>>? _shelvesStream;
  double _dragOffsetY = 0;
  double _dragResetStartY = 0;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _dragResetController = AnimationController(vsync: this, duration: AppMotion.short)
      ..addListener(() {
        final t = AppMotion.curve.transform(_dragResetController.value);
        setState(() => _dragOffsetY = lerpDouble(_dragResetStartY, 0, t)!);
      });
    _initCurves();
    if (getIt.isRegistered<FicsDao>()) {
      _ficStream = getIt<FicsDao>().queryFic(widget.fic.id).watchSingleOrNull();
    }
    if (getIt.isRegistered<ShelvesDao>()) {
      _shelvesStream = getIt<ShelvesDao>().queryShelvesForFic(widget.fic.id).watch();
    }
  }

  void _initCurves() {
    final curve = widget.disableAnimations ? Curves.linear : M3EMotion.emphasizedDecelerate;
    final reverseCurve = widget.disableAnimations ? Curves.linear : Curves.easeInOutCubic;
    _entranceCurve = CurvedAnimation(
      parent: widget.animation,
      curve: curve,
      reverseCurve: reverseCurve,
    );
    _exitCurve = CurvedAnimation(
      parent: widget.animation,
      curve: widget.disableAnimations ? Curves.linear : Curves.easeOutCubic,
      reverseCurve: widget.disableAnimations
          ? Curves.linear
          : const Interval(0, 0.45, curve: Curves.easeOut),
    );
    _dockOpacity = widget.disableAnimations
        ? _entranceCurve
        : CurvedAnimation(
            parent: widget.animation,
            curve: const Interval(0.18, 1, curve: M3EMotion.emphasizedDecelerate),
            reverseCurve: const Interval(0.55, 1, curve: Curves.easeIn),
          );
    _dockSlide = Tween<Offset>(
      begin: widget.disableAnimations ? .zero : const Offset(0, -0.35),
      end: .zero,
    ).animate(_dockOpacity);
  }

  @override
  void didUpdateWidget(covariant _LibraryQuickTriageOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.disableAnimations != widget.disableAnimations) {
      _disposeCurves();
      _initCurves();
    }
  }

  void _disposeCurves() {
    _entranceCurve.dispose();
    _exitCurve.dispose();
    if (!identical(_dockOpacity, _entranceCurve)) {
      _dockOpacity.dispose();
    }
  }

  @override
  void dispose() {
    _disposeCurves();
    _dragResetController.dispose();
    super.dispose();
  }

  void _dismiss() {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    Navigator.of(context).pop();
  }

  void _dismissAndRun(VoidCallback? callback) {
    _dismiss();
    callback?.call();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_dragResetController.isAnimating) _dragResetController.stop();
    setState(() {
      _dragOffsetY = (_dragOffsetY + details.delta.dy).clamp(_maxUpwardDrag, 220);
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffsetY > _dismissDragThreshold || velocity > _dismissVelocityThreshold) {
      AppHaptics.select();
      _dismiss();
      return;
    }
    if (widget.disableAnimations) {
      setState(() => _dragOffsetY = 0);
      return;
    }
    _dragResetStartY = _dragOffsetY;
    _dragResetController.forward(from: 0);
  }

  Future<void> _onStatusChanged(Fic fic, ReadStatus newStatus) async {
    final isFinishing = newStatus == .finished && fic.readStatus != .finished;
    if (isFinishing) {
      _dismiss();
      final targetContext = widget.callerContext.mounted ? widget.callerContext : context;
      await changeReadStatus(targetContext, fic, newStatus);
      return;
    }
    await changeReadStatus(context, fic, newStatus);
  }

  Future<void> _onStepChapter(Fic fic, int chapter) async {
    await saveReadChapter(context, fic, chapter);
  }

  Future<void> _onRatingChanged(Fic fic, int rating) async {
    if (!getIt.isRegistered<FicsDao>()) return;
    try {
      await getIt<FicsDao>().updateRating(fic.id, rating == 0 ? null : rating);
    } catch (e, stackTrace) {
      if (getIt.isRegistered<ErrorReporter>()) {
        getIt<ErrorReporter>().handle(
          e,
          stackTrace,
          context: mounted ? context : null,
          message: "Couldn't update rating. Try again",
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final safePadding = MediaQuery.paddingOf(context);

    return Material(
      type: .transparency,
      child: Stack(
        fit: .expand,
        children: [
          FadeTransition(
            opacity: _exitCurve,
            child: GestureDetector(
              behavior: .opaque,
              onTap: _dismiss,
              child: ColoredBox(color: scheme.scrim.alphaPercent(56)),
            ),
          ),
          SafeArea(
            child: GestureDetector(
              behavior: .translucent,
              onTap: _dismiss,
              child: StreamBuilder<Fic?>(
                stream: _ficStream,
                initialData: widget.fic,
                builder: (context, ficSnap) {
                  final activeFic = ficSnap.data ?? widget.fic;
                  return StreamBuilder<List<Shelf>>(
                    stream: _shelvesStream,
                    initialData: const <Shelf>[],
                    builder: (context, shelvesSnap) {
                      final shelves = shelvesSnap.data ?? const <Shelf>[];
                      return AnimatedBuilder(
                        animation: _entranceCurve,
                        builder: (context, child) {
                          final t = _entranceCurve.value.clamp(0.0, 1.0);
                          return CustomSingleChildLayout(
                            delegate: _AnchorTriageLayoutDelegate(
                              sourceRect: widget.sourceRect,
                              safePadding: safePadding,
                              maxCardWidth: _maxCardWidth,
                              progress: widget.disableAnimations ? 1 : t,
                              dragOffsetY: _dragOffsetY,
                            ),
                            child: Transform.scale(
                              alignment: .topCenter,
                              scale: widget.disableAnimations ? 1.0 : lerpDouble(0.95, 1.0, t)!,
                              child: FadeTransition(opacity: _exitCurve, child: child),
                            ),
                          );
                        },
                        child: RepaintBoundary(
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: GestureDetector(
                              onVerticalDragUpdate: _onVerticalDragUpdate,
                              onVerticalDragEnd: _onVerticalDragEnd,
                              child: Column(
                                mainAxisSize: .min,
                                crossAxisAlignment: .stretch,
                                spacing: AppSpacing.sm,
                                children: [
                                  _EditorialPreviewCard(
                                    fic: activeFic,
                                    update: widget.update,
                                    showQuickControls:
                                        widget.showQuickControls && getIt.isRegistered<FicsDao>(),
                                    onPressed: () => _dismissAndRun(widget.onOpenDetails),
                                    onStatusChanged: (s) =>
                                        unawaited(_onStatusChanged(activeFic, s)),
                                    onStepChapter: (c) => unawaited(_onStepChapter(activeFic, c)),
                                    onRatingChanged: (r) =>
                                        unawaited(_onRatingChanged(activeFic, r)),
                                  ),
                                  if (!widget.actions.isEmpty)
                                    FadeTransition(
                                      opacity: _dockOpacity,
                                      child: SlideTransition(
                                        position: _dockSlide,
                                        child: _EditorialActionDock(
                                          fic: activeFic,
                                          shelves: shelves,
                                          actions: widget.actions,
                                          onSelect: (callback) {
                                            AppHaptics.select();
                                            _dismissAndRun(callback);
                                          },
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnchorTriageLayoutDelegate extends SingleChildLayoutDelegate {
  const new({
    required this.sourceRect,
    required this.safePadding,
    required this.maxCardWidth,
    required this.progress,
    required this.dragOffsetY,
  });

  final Rect? sourceRect;
  final EdgeInsets safePadding;
  final double maxCardWidth;
  final double progress;
  final double dragOffsetY;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxW = (constraints.maxWidth - AppSpacing.lg * 2).clamp(0.0, maxCardWidth);
    final maxH = (constraints.maxHeight - AppSpacing.sm * 2).clamp(0.0, constraints.maxHeight);
    return BoxConstraints(minWidth: maxW, maxWidth: maxW, maxHeight: maxH);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const minTop = AppSpacing.sm;
    final maxBottom = (size.height - AppSpacing.sm).clamp(minTop, size.height);
    final maxAllowedTop = (maxBottom - childSize.height).clamp(minTop, maxBottom);

    final dx = switch (sourceRect) {
      final rect? => ((rect.center.dx - safePadding.left) - childSize.width / 2).clamp(
        AppSpacing.lg,
        (size.width - childSize.width - AppSpacing.lg).clamp(AppSpacing.lg, size.width),
      ),
      null => (size.width - childSize.width) / 2,
    };

    if (sourceRect == null) {
      final centeredTop = ((size.height - childSize.height) / 2).clamp(minTop, maxAllowedTop);
      return Offset(dx, centeredTop + dragOffsetY);
    }

    final rawSourceTop = sourceRect!.top - safePadding.top;
    final startTop = rawSourceTop.clamp(minTop, maxBottom);
    final targetTop = rawSourceTop.clamp(minTop, maxAllowedTop);
    final dy = lerpDouble(startTop, targetTop + dragOffsetY, progress)!;
    return Offset(dx, dy);
  }

  @override
  bool shouldRelayout(covariant _AnchorTriageLayoutDelegate oldDelegate) =>
      oldDelegate.sourceRect != sourceRect ||
      oldDelegate.safePadding != safePadding ||
      oldDelegate.maxCardWidth != maxCardWidth ||
      oldDelegate.progress != progress ||
      oldDelegate.dragOffsetY != dragOffsetY;
}

class _EditorialPreviewCard extends StatelessWidget {
  const new({
    required this.fic,
    required this.showQuickControls,
    required this.onPressed,
    required this.onStatusChanged,
    required this.onStepChapter,
    required this.onRatingChanged,
    this.update,
  });

  static const double _coverWidth = 64;
  static final _wordCountFormat = NumberFormat.compact();

  final Fic fic;
  final RefreshUpdate? update;
  final bool showQuickControls;
  final VoidCallback onPressed;
  final ValueChanged<ReadStatus> onStatusChanged;
  final ValueChanged<int> onStepChapter;
  final ValueChanged<int> onRatingChanged;

  static String _formatReadTime(Fic fic) {
    final isRemaining = fic.readStatus == .reading && (fic.chapters ?? 0) > 1;
    final fraction = isRemaining
        ? (1 - ((fic.readChapter ?? 1) / fic.chapters!).clamp(0.0, 1.0))
        : 1.0;
    final minutes = ((fic.words * fraction) / 250).round().clamp(1, 99999);
    final label = minutes < 60
        ? '~${minutes}m'
        : minutes % 60 == 0
        ? '~${minutes ~/ 60}h'
        : '~${minutes ~/ 60}h ${minutes % 60}m';
    return isRemaining ? '$label left' : label;
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final description = fic.description?.trim();
    final statusTone = switch (fic.readStatus) {
      .reading => scheme.emphasis,
      .finished => scheme.success,
      .abandoned => scheme.danger,
      _ => null,
    };

    return M3ECard(
      key: const ValueKey('library_quick_triage_preview'),
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      borderRadius: .circular(AppRadius.xl),
      padding: const .all(AppSpacing.lg),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        spacing: AppSpacing.md,
        children: [
          Row(
            crossAxisAlignment: .start,
            spacing: AppSpacing.md,
            children: [
              FicCover(fic: fic, width: _coverWidth),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      fic.title,
                      style: theme.typography.emphasized.titleMedium.copyWith(
                        color: scheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: .ellipsis,
                    ),
                    Text(
                      '${fic.author} · ${_wordCountFormat.format(fic.words)} words · ${_formatReadTime(fic)}',
                      style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                      maxLines: 2,
                      overflow: .ellipsis,
                    ),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: .center,
                      children: [
                        StatusPill(
                          label: fic.readStatus.label,
                          color: statusTone ?? scheme.onSurface,
                          background: statusTone == null ? scheme.onSurface.alphaPercent(5) : null,
                        ),
                        if (update case final activeUpdate?) RefreshUpdateBadge(activeUpdate),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (description != null && description.isNotEmpty)
            Text(
              description,
              maxLines: 6,
              overflow: .ellipsis,
              style: theme.typeScale.bodyMedium.copyWith(color: scheme.onSurface),
            )
          else
            Text(
              'No synopsis saved yet.',
              style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
            ),
          if (showQuickControls)
            _EditorialProgressPill(
              fic: fic,
              onStatusChanged: onStatusChanged,
              onStepChapter: onStepChapter,
              onRatingChanged: onRatingChanged,
            ),
        ],
      ),
    );
  }
}

class _EditorialProgressPill extends StatelessWidget {
  const new({
    required this.fic,
    required this.onStatusChanged,
    required this.onStepChapter,
    required this.onRatingChanged,
  });

  static const double _starSize = 24;

  final Fic fic;
  final ValueChanged<ReadStatus> onStatusChanged;
  final ValueChanged<int> onStepChapter;
  final ValueChanged<int> onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final foreground = scheme.readStatusForeground(fic.readStatus);
    final total = fic.chapters ?? 1;
    final current = (fic.readChapter ?? 1).clamp(1, total);

    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.curve,
      padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: fic.readStatus == .unread
            ? scheme.surfaceContainerHighest
            : scheme.readStatusSurface(fic.readStatus),
        borderRadius: .circular(AppRadius.lg),
      ),
      child: AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.curve,
        alignment: .topCenter,
        child: switch (fic.readStatus) {
          .reading || .abandoned when total > 1 => Row(
            spacing: AppSpacing.sm,
            children: [
              ChapterCount(
                current: current,
                total: total,
                compact: true,
                color: foreground,
              ).expanded(),
              ChapterStepButtons(current: current, max: total, onChanged: onStepChapter),
            ],
          ),
          .finished => Row(
            spacing: AppSpacing.sm,
            children: [
              StarRatingFormField(
                value: fic.rating ?? 0,
                size: _starSize,
                onChanged: onRatingChanged,
              ),
              const Spacer(),
              M3EButton.icon(
                onPressed: () => onStatusChanged(.reading),
                icon: const Icon(M3EIcons.autorenew_rounded),
                label: const Text('Re-read'),
                decoration: buttonColors(scheme.success.alphaPercent(22), foreground),
              ),
            ],
          ),
          .reading => Row(
            children: [
              M3EButton.icon(
                onPressed: () => onStatusChanged(.finished),
                icon: const Icon(M3EIcons.check_rounded),
                label: const Text('Mark finished'),
                decoration: buttonColors(scheme.primary, scheme.onPrimary),
              ).expanded(),
            ],
          ),
          _ => Row(
            spacing: AppSpacing.sm,
            children: [
              M3EButton.icon(
                onPressed: () => onStatusChanged(.reading),
                icon: const Icon(M3EIcons.play_arrow_rounded),
                label: const Text('Start reading'),
                decoration: buttonColors(scheme.primary, scheme.onPrimary),
              ).expanded(),
              M3EIconButton(
                icon: const Icon(M3EIcons.check_rounded),
                tooltip: 'Mark finished',
                variant: .tonal,
                onPressed: () => onStatusChanged(.finished),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _EditorialActionDock extends StatelessWidget {
  const new({
    required this.fic,
    required this.shelves,
    required this.actions,
    required this.onSelect,
  });

  final Fic fic;
  final List<Shelf> shelves;
  final QuickTriageActions actions;
  final ValueChanged<VoidCallback> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      borderRadius: .circular(AppRadius.round),
      padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          if (actions.onManageShelves case final manageShelves?)
            M3EButton.icon(
              style: .tonal,
              onPressed: () => onSelect(() => unawaited(manageShelves(fic, shelves))),
              icon: const Icon(M3EIcons.library_books),
              label: Text(shelves.isEmpty ? 'Shelves' : 'Shelves (${shelves.length})'),
            )
          else
            const SizedBox.shrink(),
          Row(
            mainAxisSize: .min,
            spacing: AppSpacing.xs,
            children: [
              if (actions.onDownload case final download?)
                M3EIconButton(
                  variant: .tonal,
                  tooltip: 'Download EPUB',
                  icon: const Icon(M3EIcons.download_rounded),
                  onPressed: () => onSelect(() => download(fic)),
                ),
              if (actions.onEdit case final edit?)
                M3EIconButton(
                  variant: .tonal,
                  tooltip: 'Edit details',
                  icon: const Icon(M3EIcons.edit_rounded),
                  onPressed: () => onSelect(() => edit(fic)),
                ),
              if (actions.onMoveToTrash case final trash?)
                M3EIconButton(
                  variant: .tonal,
                  tooltip: 'Move to trash',
                  icon: Icon(M3EIcons.delete_outline_rounded, color: scheme.error),
                  onPressed: () => onSelect(() => trash(fic)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
