import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:injectable/injectable.dart';

const _throttle = Duration(minutes: 15);
const _budget = Duration(seconds: 60);

@Environment(appEnvironment)
@singleton
class RefreshCatchUp {
  new(
    this._settings,
    this._refreshDao,
    this._refreshService,
    this._connection,
    this._errorReporter, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  @factoryMethod
  static RefreshCatchUp create(
    Settings settings,
    RefreshDao refreshDao,
    FicRefreshService refreshService,
    ConnectionService connection,
    ErrorReporter errorReporter,
  ) => RefreshCatchUp(settings, refreshDao, refreshService, connection, errorReporter);

  final Settings _settings;
  final RefreshDao _refreshDao;
  final FicRefreshService _refreshService;
  final ConnectionService _connection;
  final ErrorReporter _errorReporter;
  final DateTime Function() _now;
  DateTime? _lastRun;

  Future<void> run() async {
    try {
      final now = _now();
      if (!_settings.checkOngoingFics.value || !_connection.isConnected.value) return;
      if (_lastRun case final last? when now.difference(last) < _throttle) return;
      if (await _refreshDao.countDue(now) == 0) return;

      _lastRun = now;
      await _refreshService.run(budget: _budget);
    } catch (error, stackTrace) {
      _errorReporter.log(error, stackTrace);
    }
  }
}
