import 'package:ficshelf/features/milestones/catalog/habits.dart';
import 'package:ficshelf/features/milestones/catalog/library.dart';
import 'package:ficshelf/features/milestones/catalog/reading.dart';
import 'package:ficshelf/features/milestones/catalog/seasonal.dart';
import 'package:ficshelf/features/milestones/milestone.dart';

const List<Milestone> kAllMilestones = [
  ...libraryMilestones,
  ...readingMilestones,
  ...habitsMilestones,
  ...seasonalMilestones,
];

final Map<String, Milestone> kMilestonesById = {for (final m in kAllMilestones) m.id: m};
