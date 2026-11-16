import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

sealed class DashboardNotice {
  const new();

  String get key;
  IconData get icon;
  String get title;
  String get body;
}

final class MilestoneNotice extends DashboardNotice {
  const new(this.milestone);
  final Milestone milestone;

  @override
  String get key => 'milestone_${milestone.id}';

  @override
  IconData get icon => milestone.icon;

  @override
  String get title => milestone.title;

  @override
  String get body => milestone.description;
}

final class FicUpdateNotice extends DashboardNotice {
  const new(this.fic, this.update);
  final Fic fic;
  final RefreshUpdate update;

  @override
  String get key => 'update_${fic.id}';

  @override
  IconData get icon => switch (update) {
    .newChapters => M3EIcons.update,
    .completed => M3EIcons.check_circle,
  };

  @override
  String get title => update.label;

  @override
  String get body => '${fic.title} · ${fic.author}';
}
