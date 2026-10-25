import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BiometricLockSwitch extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key, this.semanticLabel});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return M3ESwitch(
      value: value,
      onChanged: onChanged,
      selectedIcon: const Icon(M3EIcons.lock, size: AppIconSize.sm),
      unselectedIcon: const Icon(M3EIcons.lock_open, size: AppIconSize.sm),
      semanticLabel: semanticLabel,
    );
  }
}
