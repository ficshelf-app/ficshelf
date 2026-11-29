import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef DiscoveryState = ({
  List<Fic> finished,
  List<Fic> latest,
  bool isLoading,
  Object? error,
  VoidCallback onRetry,
});

DiscoveryState useDiscovery() {
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();

  final attempt = useState(0);
  final finishedSnapshot = useStream(
    useMemoized(() => db.queryRecentlyFinished(5).watch(), [attempt.value]),
  );
  final latestSnapshot = useStream(
    useMemoized(() => db.queryLatestUnread(5).watch(), [attempt.value]),
  );
  final onRetry = useCallback(() => attempt.value++, [attempt]);

  final failedSnapshot = finishedSnapshot.hasError ? finishedSnapshot : latestSnapshot;
  final error = failedSnapshot.error;
  useEffect(() {
    if (error != null) errorReporter.log(error, failedSnapshot.stackTrace);
    return null;
  }, [error]);

  return (
    finished: finishedSnapshot.data ?? const <Fic>[],
    latest: latestSnapshot.data ?? const <Fic>[],
    isLoading:
        (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData),
    error: error,
    onRetry: onRetry,
  );
}
