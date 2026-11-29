import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef DiscoveryState = ({List<Fic> finished, List<Fic> latest, bool isLoading});

DiscoveryState useDiscovery() {
  final context = useContext();
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();

  final finishedSnapshot = useStream(useMemoized(() => db.queryRecentlyFinished(5).watch()));
  final latestSnapshot = useStream(useMemoized(() => db.queryLatestUnread(5).watch()));

  void useReportStreamError(AsyncSnapshot<Object?> snapshot, String message) {
    useEffect(() {
      if (snapshot.hasError) {
        errorReporter.handle(
          snapshot.error,
          snapshot.stackTrace,
          context: context,
          message: message,
        );
      }
      return null;
    }, [snapshot.hasError]);
  }

  useReportStreamError(finishedSnapshot, "Couldn't load recently finished fics");
  useReportStreamError(latestSnapshot, "Couldn't load latest fics");

  return (
    finished: finishedSnapshot.data ?? const <Fic>[],
    latest: latestSnapshot.data ?? const <Fic>[],
    isLoading:
        (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData),
  );
}
