import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';

extension MilestoneStatsQuery on FicsDao {
  Selectable<MilestoneStats> queryMilestoneStats() {
    final metrics = {for (final m in kAllMilestones) m.metric.key: m.metric}.values;
    final columns = metrics.map((m) => '(${m.sql}) AS ${m.key}').join(', ');
    return customSelect(
      'SELECT $columns',
      readsFrom: {fics, attachedDatabase.shelves},
    ).map((row) => MilestoneStats({for (final m in metrics) m.key: row.read<int>(m.key)}));
  }
}
