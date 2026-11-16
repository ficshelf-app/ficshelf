import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/widgets/status_pill.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class RefreshUpdateBadge extends StatelessWidget {
  const new(this.update, {super.key});

  final RefreshUpdate update;

  @override
  Widget build(BuildContext context) {
    return StatusPill(
      label: switch (update) {
        .newChapters => 'New chapters',
        .completed => 'Completed',
      },
      color: M3ETheme.of(context).colorScheme.tertiary,
    );
  }
}
