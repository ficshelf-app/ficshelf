import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/domain/reading_actions.dart';
import 'package:ficshelf/core/model/fic_status.dart';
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

typedef QuickTriageActionsBuilder = List<QuickTriageAction> Function(Fic fic, List<Shelf> shelves);

class QuickTriageAction {
  const new({
    required this.label,
    required this.icon,
    required this.onTap,
    this.trailingText,
    this.isDestructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final String? trailingText;
  final bool isDestructive;
}

Future<void> showLibraryQuickTriage(
  BuildContext context, {
  required Fic fic,
  RefreshUpdate? update,
  GlobalKey? sourceKey,
  VoidCallback? onOpenDetails,
  List<QuickTriageAction> actions = const [],
  QuickTriageActionsBuilder? actionsBuilder,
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
      reverseTransitionDuration: disableAnimations ? .zero : AppMotion.short,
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
        actionsBuilder: actionsBuilder,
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
    required this.actionsBuilder,
    required this.showQuickControls,
  });

  final BuildContext callerContext;
  final Animation<double> animation;
  final bool disableAnimations;
  final Rect? sourceRect;
  final Fic fic;
  final RefreshUpdate? update;
  final VoidCallback? onOpenDetails;
  final List<QuickTriageAction> actions;
  final QuickTriageActionsBuilder? actionsBuilder;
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
  late CurvedAnimation _menuOpacity;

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
    final reverseCurve = widget.disableAnimations ? Curves.linear : M3EMotion.emphasizedAccelerate;
    _entranceCurve = CurvedAnimation(
      parent: widget.animation,
      curve: curve,
      reverseCurve: reverseCurve,
    );
    _exitCurve = CurvedAnimation(
      parent: widget.animation,
      curve: widget.disableAnimations ? Curves.linear : Curves.easeOutCubic,
      reverseCurve: reverseCurve,
    );
    _menuOpacity = widget.disableAnimations
        ? _entranceCurve
        : CurvedAnimation(
            parent: widget.animation,
            curve: const Interval(0.18, 1, curve: M3EMotion.emphasizedDecelerate),
            reverseCurve: const Interval(0, 0.85, curve: M3EMotion.emphasizedAccelerate),
          );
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
    if (!identical(_menuOpacity, _entranceCurve)) {
      _menuOpacity.dispose();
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
    final screenSize = MediaQuery.sizeOf(context);
    final safePadding = MediaQuery.paddingOf(context);

    final targetWidth = (screenSize.width - AppSpacing.lg * 2).clamp(0.0, _maxCardWidth);
    final sourceCenterY = widget.sourceRect?.center.dy;
    final screenCenterY = (safePadding.top + screenSize.height - safePadding.bottom) / 2;
    final startOffsetY = sourceCenterY == null
        ? 0.0
        : (sourceCenterY - screenCenterY).clamp(-200.0, 200.0);
    final startScale = widget.sourceRect == null || targetWidth <= 0
        ? 0.94
        : (widget.sourceRect!.width / targetWidth).clamp(0.88, 0.98);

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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxCardWidth),
                  child: SingleChildScrollView(
                    padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                    physics: const BouncingScrollPhysics(),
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
                            final resolvedActions =
                                widget.actionsBuilder?.call(activeFic, shelves) ?? widget.actions;

                            return AnimatedBuilder(
                              animation: _entranceCurve,
                              builder: (context, child) {
                                final t = _entranceCurve.value.clamp(0.0, 1.0);
                                final translateY = widget.disableAnimations
                                    ? _dragOffsetY
                                    : lerpDouble(startOffsetY, 0, t)! + _dragOffsetY;
                                final scale = widget.disableAnimations
                                    ? 1.0
                                    : lerpDouble(startScale, 1.0, t)!;
                                return Transform.translate(
                                  offset: Offset(0, translateY),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Opacity(opacity: t, child: child),
                                  ),
                                );
                              },
                              child: RepaintBoundary(
                                child: GestureDetector(
                                  onVerticalDragUpdate: _onVerticalDragUpdate,
                                  onVerticalDragEnd: _onVerticalDragEnd,
                                  child: Column(
                                    mainAxisSize: .min,
                                    crossAxisAlignment: .stretch,
                                    spacing: AppSpacing.sm,
                                    children: [
                                      _FocusedFicPreviewCard(
                                        fic: activeFic,
                                        update: widget.update,
                                        showQuickControls:
                                            widget.showQuickControls &&
                                            getIt.isRegistered<FicsDao>(),
                                        onPressed: () => _dismissAndRun(widget.onOpenDetails),
                                        onStatusChanged: (s) =>
                                            unawaited(_onStatusChanged(activeFic, s)),
                                        onStepChapter: (c) =>
                                            unawaited(_onStepChapter(activeFic, c)),
                                        onRatingChanged: (r) =>
                                            unawaited(_onRatingChanged(activeFic, r)),
                                      ),
                                      if (resolvedActions.isNotEmpty)
                                        FadeTransition(
                                          opacity: _menuOpacity,
                                          child: _QuickTriageActionMenu(
                                            actions: resolvedActions,
                                            onSelect: (action) {
                                              AppHaptics.select();
                                              _dismissAndRun(action.onTap);
                                            },
                                          ),
                                        ),
                                    ],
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusedFicPreviewCard extends StatelessWidget {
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
  static const int _maxVisibleTags = 3;
  static final _wordCountFormat = NumberFormat.compact();

  final Fic fic;
  final RefreshUpdate? update;
  final bool showQuickControls;
  final VoidCallback onPressed;
  final ValueChanged<ReadStatus> onStatusChanged;
  final ValueChanged<int> onStepChapter;
  final ValueChanged<int> onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final tags = fic.tagList;
    final visibleTags = tags.take(_maxVisibleTags).toList();
    final remainingTags = tags.length - visibleTags.length;
    final description = fic.description?.trim();
    final sourceHost = _formatSourceHost(fic.source);
    final statusTone = switch (fic.readStatus) {
      .reading => scheme.emphasis,
      .finished => scheme.success,
      .abandoned => scheme.danger,
      _ => null,
    };
    final ficStatusColor = fic.status == FicStatus.complete ? scheme.success : scheme.tertiary;

    return M3ECard(
      key: const ValueKey('library_quick_triage_preview'),
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      borderRadius: .circular(AppRadius.xl),
      padding: const .all(AppSpacing.md),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        spacing: AppSpacing.sm,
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
                      fic.author,
                      style: theme.typeScale.bodySmall.copyWith(
                        color: scheme.onSurface.alphaPercent(75),
                      ),
                      maxLines: 1,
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
          _MetadataSummary(
            fic: fic,
            sourceHost: sourceHost,
            ficStatusColor: ficStatusColor,
            wordCountFormat: _wordCountFormat,
          ),
          if (visibleTags.isNotEmpty)
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in visibleTags) _TagPill(label: tag),
                if (remainingTags > 0) _TagPill(label: '+$remainingTags more', isMuted: true),
              ],
            ),
          if (description != null && description.isNotEmpty)
            Text(
              description,
              maxLines: 2,
              overflow: .ellipsis,
              style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
            ),
          if (showQuickControls)
            _QuickReadingControls(
              fic: fic,
              onStatusChanged: onStatusChanged,
              onStepChapter: onStepChapter,
              onRatingChanged: onRatingChanged,
            ),
        ],
      ),
    );
  }

  static String? _formatSourceHost(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    final host = Uri.tryParse(source.trim())?.host ?? '';
    if (host.isEmpty) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }
}

class _QuickReadingControls extends StatelessWidget {
  const new({
    required this.fic,
    required this.onStatusChanged,
    required this.onStepChapter,
    required this.onRatingChanged,
  });

  static const double _starSize = 28;

  final Fic fic;
  final ValueChanged<ReadStatus> onStatusChanged;
  final ValueChanged<int> onStepChapter;
  final ValueChanged<int> onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final status = fic.readStatus;
    final surface = switch (status) {
      .unread => scheme.surfaceContainerHighest,
      _ => scheme.readStatusSurface(status),
    };
    final foreground = scheme.readStatusForeground(status);
    final total = fic.chapters ?? 1;
    final current = (fic.readChapter ?? 1).clamp(1, total);

    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.curve,
      decoration: BoxDecoration(color: surface, borderRadius: .circular(AppRadius.lg)),
      padding: const .all(AppSpacing.md),
      child: AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.curve,
        alignment: .topCenter,
        child: switch (status) {
          .reading || .abandoned => Column(
            crossAxisAlignment: .stretch,
            spacing: AppSpacing.sm,
            children: [
              if (total > 1)
                ChapterCount(current: current, total: total, compact: true, color: foreground),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  if (total > 1)
                    ChapterStepButtons(current: current, max: total, onChanged: onStepChapter)
                  else
                    Text(
                      status.label,
                      style: theme.typography.emphasized.labelLarge.copyWith(color: foreground),
                    ),
                  const Spacer(),
                  M3EButton.icon(
                    onPressed: () => onStatusChanged(status == .reading ? .finished : .reading),
                    icon: Icon(
                      status == .reading ? M3EIcons.check_rounded : M3EIcons.play_arrow_rounded,
                    ),
                    label: Text(status == .reading ? 'Mark finished' : 'Continue'),
                    decoration: buttonColors(scheme.primary, scheme.onPrimary),
                  ),
                ],
              ),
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

class _MetadataSummary extends StatelessWidget {
  const new({
    required this.fic,
    required this.sourceHost,
    required this.ficStatusColor,
    required this.wordCountFormat,
  });

  final Fic fic;
  final String? sourceHost;
  final Color ficStatusColor;
  final NumberFormat wordCountFormat;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final baseStyle = theme.typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant);

    final chapterText = switch ((fic.readChapter, fic.chapters)) {
      (final read?, final total?) when read > 0 => 'Ch. $read/$total',
      (_, final total?) => '$total ch.',
      (final read?, null) when read > 0 => 'Ch. $read',
      _ => null,
    };

    final rating = fic.rating;
    final ratingText = rating != null && rating > 0
        ? '${(rating / 2).toStringAsFixed(rating.isEven ? 0 : 1)}/5'
        : null;

    final updatedText = fic.updatedAt != null ? DateFormat('MMM y').format(fic.updatedAt!) : null;

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: '${wordCountFormat.format(fic.words)} words'),
          if (chapterText != null) TextSpan(text: ' · $chapterText'),
          const TextSpan(text: ' · '),
          TextSpan(
            text: fic.status.label,
            style: theme.typography.emphasized.labelLarge.copyWith(color: ficStatusColor),
          ),
          if (ratingText != null) ...[
            const TextSpan(text: ' · '),
            WidgetSpan(
              alignment: .middle,
              child: Padding(
                padding: const .only(right: AppSpacing.xxs),
                child: Icon(M3EIcons.star, size: AppIconSize.sm, color: scheme.warning),
              ),
            ),
            TextSpan(text: ratingText),
          ],
          if (updatedText != null) TextSpan(text: ' · $updatedText'),
          if (sourceHost != null) TextSpan(text: ' · $sourceHost'),
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const new({required this.label, this.isMuted = false});

  final String label;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        color: isMuted ? scheme.onSurface.alphaPercent(6) : scheme.surfaceContainerHighest,
        borderRadius: .circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: theme.typeScale.labelSmall.copyWith(color: scheme.onSurfaceVariant),
        maxLines: 1,
        overflow: .ellipsis,
      ),
    );
  }
}

class _QuickTriageActionMenu extends StatelessWidget {
  const new({required this.actions, required this.onSelect});

  final List<QuickTriageAction> actions;
  final ValueChanged<QuickTriageAction> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final menuTheme = theme.menuTheme;
    final palette = menuTheme.colors(scheme);

    final nodes = <M3EMenuNode>[];
    var insertedDestructiveDivider = false;
    for (final action in actions) {
      if (action.isDestructive && !insertedDestructiveDivider && nodes.isNotEmpty) {
        nodes.add(const M3EMenuDivider());
        insertedDestructiveDivider = true;
      }
      nodes.add(
        M3EMenuEntry(
          label: action.label,
          leading: Icon(action.icon),
          trailingText: action.trailingText,
          isDestructive: action.isDestructive,
          value: action,
        ),
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(color: palette.container, shape: menuTheme.containerShape),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: menuTheme.containerShape),
        child: Padding(
          padding: .symmetric(
            vertical: menuTheme.verticalPadding,
            horizontal: menuTheme.contentHorizontalPadding,
          ),
          child: M3EMenuContent(
            nodes: nodes,
            closeOnSelect: false,
            autofocusFirst: false,
            onSelect: (value) {
              if (value is QuickTriageAction) onSelect(value);
            },
          ),
        ),
      ),
    );
  }
}
