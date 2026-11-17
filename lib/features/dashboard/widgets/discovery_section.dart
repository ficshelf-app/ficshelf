import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DiscoverySection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    const options = {'latest': 'Just Added', 'finished': 'Recently Finished'};
    final category = useState(options.keys.first);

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

    useReportStreamError(finishedSnapshot, 'Error loading recently finished fics');
    useReportStreamError(latestSnapshot, 'Error loading latest fics');

    final isFinished = category.value == 'finished';
    final fics = isFinished
        ? finishedSnapshot.data ?? const <Fic>[]
        : latestSnapshot.data ?? const <Fic>[];
    final isLoading =
        (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData);

    return Column(
      children: [
        Align(
          alignment: .centerLeft,
          child: M3EButtonGroup(
            actions: [for (final e in options.entries) M3EButtonGroupAction(label: Text(e.value))],
            selectedIndex: options.keys.toList().indexOf(category.value),
            onSelectedIndexChanged: (index) {
              if (index != null) category.value = options.keys.elementAt(index);
            },
            type: .connected,
            size: M3EButtonSize.xs,
          ).paddingHorizontal(AppSpacing.sm),
        ),
        const SizedBox(height: AppSpacing.sm),
        DiscoveryList(
          fics: fics,
          isLoading: isLoading,
          onSeeAll: () => context.router.navigate(
            LibraryRoute(status: isFinished ? ReadStatus.finished.value : ReadStatus.unread.value),
          ),
        ),
      ],
    );
  }
}
