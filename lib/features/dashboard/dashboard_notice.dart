import 'package:ficshelf/features/milestones/milestone.dart';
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
