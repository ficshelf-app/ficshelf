import 'dart:async';

import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_stats_query.dart';
import 'package:injectable/injectable.dart';

@Environment(appEnvironment)
@singleton
class MilestoneService {
  new(this._fics, this._milestones, this._errorReporter);

  final FicsDao _fics;
  final MilestonesDao _milestones;
  final ErrorReporter _errorReporter;
  StreamSubscription<void>? _subscription;

  @factoryMethod
  static MilestoneService create(
    FicsDao fics,
    MilestonesDao milestones,
    ErrorReporter errorReporter,
  ) => MilestoneService(fics, milestones, errorReporter)..start();

  void start() {
    _subscription ??= _fics
        .queryMilestoneStats()
        .watchSingle()
        .asyncMap(_recordUnlocks)
        .listen(null, onError: _errorReporter.log);
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _recordUnlocks(MilestoneStats stats) async {
    final stored = {
      for (final unlock in await _milestones.queryUnlocks().get()) unlock.milestoneId,
    };
    final earned = [
      for (final m in kAllMilestones)
        if (m.isUnlocked(stats) && !stored.contains(m.id)) m.id,
    ];
    if (earned.isNotEmpty) await _milestones.insertUnlocks(earned, DateTime.now().toUtc());
  }
}
