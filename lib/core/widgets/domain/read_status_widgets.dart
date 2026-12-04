import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ReadStatusPill extends StatelessWidget {
  const new(this.status, {super.key});

  final ReadStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final tone = switch (status) {
      .reading => scheme.emphasis,
      .finished => scheme.success,
      .abandoned => scheme.danger,
      _ => null,
    };
    return StatusPill(
      label: status.label,
      color: tone ?? scheme.onSurface,
      background: tone == null ? scheme.onSurface.alphaPercent(5) : null,
    );
  }
}

class ReadStatusPanel extends StatelessWidget {
  const new({
    required this.status,
    required this.child,
    this.color,
    this.padding = const .all(AppSpacing.lg),
    this.radius = AppRadius.xl,
    super.key,
  });

  final ReadStatus status;
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.curve,
      decoration: BoxDecoration(
        color: color ?? scheme.readStatusSurface(status),
        borderRadius: .circular(radius),
      ),
      padding: padding,
      child: AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.curve,
        alignment: .topCenter,
        child: child,
      ),
    );
  }
}
