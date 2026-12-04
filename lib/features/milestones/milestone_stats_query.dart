import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';

extension KnownUnlocksQuery on MilestonesDao {
  Selectable<MilestoneUnlock> queryKnownUnlocks() =>
      queryUnlocks()..where((t) => t.milestoneId.isIn(kMilestonesById.keys));
}

extension MilestoneStatsQuery on FicsDao {
  Selectable<MilestoneStats> queryMilestoneStats() {
    final metrics = {
      for (final metric in kAllMilestones.map((m) => m.metric).nonNulls) metric.key: metric,
    }.values;
    final columns = metrics.map((m) => '(${m.sql}) AS ${m.key}').join(', ');
    return customSelect(
      'SELECT $columns',
      readsFrom: {fics, attachedDatabase.shelves},
    ).map((row) => MilestoneStats({for (final m in metrics) m.key: row.read<int>(m.key)}));
  }
}
