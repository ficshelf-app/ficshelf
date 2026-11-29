import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BusyIcon extends StatelessWidget {
  const new({required this.busy, required this.icon, this.color, super.key});

  final bool busy;
  final Widget icon;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      busy ? M3ELoadingIndicator(size: AppIconSize.lg, color: color) : icon;
}
