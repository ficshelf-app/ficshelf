import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class PairingChip extends StatelessWidget {
  const new({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final chip = theme.chipTheme;
    final scheme = theme.colorScheme;
    final shape = chip.shape;

    return Material(
      color: scheme.pairingSurface,
      shape: shape,
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: shape,
        child: Container(
          height: chip.height,
          padding: .only(
            left: chip.startPadding(type: .assist, hasLeading: true, hasAvatar: false),
            right: chip.endPaddingFor(hasTrailing: false),
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: chip.iconLabelGap,
            children: [
              Icon(M3EIcons.favorite, size: chip.iconSize, color: scheme.pairing),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: theme.typeScale.labelLarge.copyWith(color: scheme.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
