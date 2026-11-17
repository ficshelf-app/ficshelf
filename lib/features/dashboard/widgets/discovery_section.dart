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
  const new({required this.category, required this.onCategoryChanged, super.key});
  final String category;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    const options = {'latest': 'Just Added', 'finished': 'Recently Finished'};
    final selectedIndex = options.keys.toList().indexOf(category);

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

    final fics = category == 'finished'
        ? finishedSnapshot.data ?? const <Fic>[]
        : latestSnapshot.data ?? const <Fic>[];
    final isLoading =
        (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData);

    final onSeeAll = useCallback(() {
      final readStatus = category == 'finished'
          ? ReadStatus.finished.value
          : ReadStatus.unread.value;
      context.router.navigate(LibraryRoute(status: readStatus));
    }, [context, category]);

    return Column(
      children: [
        Align(
          alignment: .centerLeft,
          child: M3EButtonGroup(
            actions: [for (final e in options.entries) M3EButtonGroupAction(label: Text(e.value))],
            selectedIndex: selectedIndex == -1 ? 0 : selectedIndex,
            onSelectedIndexChanged: (index) {
              if (index != null) {
                onCategoryChanged(options.keys.elementAt(index));
              }
            },
            type: .connected,
            size: M3EButtonSize.xs,
          ).paddingHorizontal(AppSpacing.sm),
        ),
        const SizedBox(height: AppSpacing.sm),
        DiscoveryList(fics: fics, isLoading: isLoading, onSeeAll: onSeeAll),
      ],
    );
  }
}
