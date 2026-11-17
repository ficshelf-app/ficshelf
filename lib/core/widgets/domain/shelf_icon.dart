import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfIcon extends StatelessWidget {
  const new({super.key, this.icon, this.color, this.size = AppIconSize.md});

  final String? icon;
  final String? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    return Icon(ShelfIcons.getIcon(icon), size: size, color: ShelfColors.of(scheme, color));
  }
}

class ShelfIconTile extends StatelessWidget {
  const new({super.key, this.icon, this.color});

  final String? icon;
  final String? color;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: ShelfColors.of(scheme, color).alphaPercent(14),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: ShelfIcon(icon: icon, color: color, size: AppIconSize.lg),
    );
  }
}
