import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/date_formats.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

final _decimalFormat = NumberFormat.decimalPattern();

Future<void> showMilestoneDetailSheet(
  BuildContext context, {
  required Milestone milestone,
  MilestoneUnlock? unlock,
  MilestoneStats? stats,
}) {
  return showM3EModalBottomSheet<void>(
    context: context,
    builder: (context) => MilestoneDetailSheet(milestone: milestone, unlock: unlock, stats: stats),
  );
}

class MilestoneDetailSheet extends StatelessWidget {
  const new({required this.milestone, super.key, this.unlock, this.stats});

  final Milestone milestone;
  final MilestoneUnlock? unlock;
  final MilestoneStats? stats;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final unlock = this.unlock;
    final stats = this.stats;
    final isUnlocked = unlock != null;
    final isFresh = unlock != null && unlock.seenAt == null;

    final (endShape, badgeColor, iconColor) = switch ((isUnlocked, isFresh)) {
      (true, true) => (M3EShapeKind.sunny, scheme.primary, scheme.onPrimary),
      (true, false) => (
        M3EShapeKind.cookie6Sided,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      (false, _) => (M3EShapeKind.circle, scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        bottomInset + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: .min,
        children: [
          _MorphingSeal(
            startKind: isUnlocked ? .circle : endShape,
            endKind: endShape,
            size: 88,
            color: badgeColor,
            child: Icon(
              isUnlocked ? milestone.icon : M3EIcons.lock_outline_rounded,
              size: AppIconSize.xl,
              color: iconColor,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            milestone.title,
            style: typeScale.headlineSmall.copyWith(
              fontWeight: AppWeight.bold,
              color: scheme.onSurface,
            ),
            textAlign: .center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            milestone.description,
            style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
            textAlign: .center,
          ),
          const SizedBox(height: AppSpacing.xl),
          _MilestoneDetailCard(milestone: milestone, unlock: unlock, stats: stats),
        ],
      ),
    );
  }
}

class _MilestoneDetailCard extends StatelessWidget {
  const new({required this.milestone, required this.unlock, required this.stats});

  final Milestone milestone;
  final MilestoneUnlock? unlock;
  final MilestoneStats? stats;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final unlock = this.unlock;
    final stats = this.stats;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      padding: const .all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          if (unlock != null) ...[
            _DetailRow(label: 'Unlocked', value: formatDayTime(unlock.unlockedAt)),
            if (stats != null && milestone.metric != null && stats[milestone.metric!] > 0)
              _DetailRow(
                label: 'Current total',
                value: _decimalFormat.format(stats[milestone.metric!]),
              ),
          ] else if (stats != null && milestone.metric != null) ...[
            _DetailRow(
              label: 'Progress',
              value:
                  '${_decimalFormat.format(stats[milestone.metric!].clamp(0, milestone.target))} / ${_decimalFormat.format(milestone.target)}',
            ),
            M3EProgressIndicator.linear(
              value: milestone.progress(stats),
              color: scheme.primary,
              trackColor: scheme.onSurface.alphaPercent(15),
              semanticsLabel: '${milestone.title} progress',
            ),
          ] else
            _DetailRow(
              label: 'Goal',
              value: _decimalFormat.format(milestone.target),
              valueStyle: typeScale.titleMedium.copyWith(fontWeight: AppWeight.medium),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const new({required this.label, required this.value, this.valueStyle});

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Row(
      mainAxisAlignment: .spaceBetween,
      spacing: AppSpacing.md,
      children: [
        Text(label, style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant)),
        Flexible(
          child: Text(
            value,
            style: valueStyle ?? typeScale.titleSmall.copyWith(color: scheme.onSurface),
            textAlign: .end,
          ),
        ),
      ],
    );
  }
}

class _MorphingSeal extends HookWidget {
  const new({
    required this.startKind,
    required this.endKind,
    required this.size,
    required this.color,
    required this.child,
  });

  final M3EShapeKind startKind;
  final M3EShapeKind endKind;
  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || startKind == endKind) {
      return M3EShapeContainer(
        kind: endKind,
        width: size,
        height: size,
        color: color,
        child: child,
      );
    }

    final controller = useAnimationController(initialValue: 0, lowerBound: 0, upperBound: 2);
    final morph = useMemoized(() => Morph(startKind.polygon, endKind.polygon), [
      startKind,
      endKind,
    ]);

    useEffect(() {
      controller.animateWith(
        SpringSimulation(M3EMotion.expressiveSpatialDefault.toDescription(), 0, 1, 0),
      );
      return null;
    }, [controller, startKind, endKind]);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, innerChild) {
        final t = controller.value;
        final scale = 0.88 + 0.12 * t;
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: size,
            height: size,
            child: ClipPath(
              clipper: _MorphShapeClipper(morph: morph, progress: t.clamp(0.0, 1.0)),
              child: ColoredBox(color: color, child: innerChild),
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _MorphShapeClipper extends CustomClipper<Path> {
  const new({required this.morph, required this.progress});

  final Morph morph;
  final double progress;

  @override
  Path getClip(Size size) {
    if (size.isEmpty) return Path();
    final source = morph.toPath(progress: progress);
    final bounds = source.getBounds();
    if (bounds.isEmpty) return Path();

    final matrix = Matrix4.identity()
      ..scaleByDouble(size.width / bounds.width, size.height / bounds.height, 1, 1)
      ..translateByDouble(-bounds.left, -bounds.top, 0, 1);
    return source.transform(matrix.storage);
  }

  @override
  bool shouldReclip(covariant _MorphShapeClipper oldClipper) {
    return oldClipper.morph != morph || oldClipper.progress != progress;
  }
}
