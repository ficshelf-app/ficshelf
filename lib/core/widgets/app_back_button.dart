import 'package:auto_route/auto_route.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppBackButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return M3EIconButton(
      icon: const Icon(M3EIcons.arrow_back_rounded),
      tooltip: 'Back',
      onPressed: () => context.router.maybePop(),
      variant: .standard,
    );
  }
}
