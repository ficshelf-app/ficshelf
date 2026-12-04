import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/dashboard/widgets/dashboard_banner_card.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/refresh/pull_to_sync.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef MilestoneProgress = ({int unlocked, int total, int unseen});

typedef DashboardControllerState = ({
  List<Fic> currentlyReading,
  List<ShelfWithStats> shelves,
  MilestoneProgress? milestoneProgress,
  List<DashboardBannerItem> banners,
  List<UnseenUpdateFic> ficUpdates,
  RefreshCallback onRefresh,
  VoidCallback onViewAllReading,
  Future<void> Function() onDismissAllBanners,
  Future<void> Function(Iterable<String> ficIds) onMarkUpdatesSeen,
  void Function(String ficId) onOpenFic,
});

DashboardControllerState useDashboardController({bool? isAndroidWebOverride}) {
  final context = useContext();
  final db = getIt<FicsDao>();
  final milestonesDao = getIt<MilestonesDao>();
  final shelvesDao = getIt<ShelvesDao>();
  final refreshDao = getIt<RefreshDao>();
  final settings = getIt<Settings>();
  final updateService = getIt.isRegistered<UpdateService>() ? getIt<UpdateService>() : null;
  final fallbackUpdateNotifier = useMemoized(() => ValueNotifier<AvailableUpdate?>(null));
  useEffect(() => fallbackUpdateNotifier.dispose, [fallbackUpdateNotifier]);

  final showPersonalProjectNotice = !useValueListenable(settings.personalProjectNoticeDismissed);
  final isAndroidWeb =
      isAndroidWebOverride ?? (kIsWeb && defaultTargetPlatform == TargetPlatform.android);
  final showAndroidAppNotice =
      isAndroidWeb && !useValueListenable(settings.androidAppNoticeDismissed);
  final availableUpdate = useValueListenable(
    updateService?.availableUpdate ?? fallbackUpdateNotifier,
  );

  final currentlyReadingSnapshot = useStream(
    useMemoized(() => db.queryCurrentlyReading(6).watch()),
    initialData: const <Fic>[],
  );
  final currentlyReading = currentlyReadingSnapshot.data ?? const <Fic>[];

  final shelvesSnapshot = useStream(useMemoized(() => shelvesDao.queryShelfStats().watch()));
  final shelves = shelvesSnapshot.data ?? const <ShelfWithStats>[];

  final unlocksSnapshot = useStream(useMemoized(() => milestonesDao.queryUnlocks().watch()));
  final knownUnlocks = useMemoized(
    () => unlocksSnapshot.data
        ?.where((unlock) => kMilestonesById.containsKey(unlock.milestoneId))
        .toList(),
    [unlocksSnapshot.data],
  );
  final milestones = useMemoized(
    () => [
      for (final unlock in knownUnlocks ?? <MilestoneUnlock>[])
        if (unlock.seenAt == null) kMilestonesById[unlock.milestoneId]!,
    ],
    [knownUnlocks],
  );
  final milestoneProgress = switch (knownUnlocks) {
    final unlocks? => (
      unlocked: unlocks.length,
      total: kAllMilestones.length,
      unseen: milestones.length,
    ),
    null => null,
  };

  final banners = useMemoized(
    () => [
      if (showPersonalProjectNotice)
        DashboardBannerItem(
          id: 'personal_project_notice',
          title: 'Personal project',
          description: 'FicShelf is a hobby project, so no support or uptime is guaranteed.',
          icon: M3EIcons.info_outline,
          shape: M3EShapeKind.clover4Leaf,
          onDismiss: () => settings.personalProjectNoticeDismissed.value = true,
        ),
      if (showAndroidAppNotice)
        DashboardBannerItem(
          id: 'android_app_notice',
          title: 'Android app available',
          description: 'Smoother performance, share-to-add, background checks, and FanFiction.net login on GitHub.',
          icon: M3EIcons.android,
          shape: M3EShapeKind.arch,
          onTap: () => unawaited(
            launchUrl(Uri.parse(latestReleasePageUrl), mode: LaunchMode.externalApplication),
          ),
          onDismiss: () => settings.androidAppNoticeDismissed.value = true,
        ),
      if (availableUpdate != null)
        DashboardBannerItem(
          id: 'update_${availableUpdate.version}',
          title: 'Update available (${availableUpdate.version})',
          description: 'Tap to open the latest release on GitHub.',
          icon: M3EIcons.download,
          onTap: () => unawaited(
            launchUrl(Uri.parse(availableUpdate.url), mode: LaunchMode.externalApplication),
          ),
          onDismiss: () => unawaited(updateService?.dismiss()),
        ),
      for (final milestone in milestones)
        DashboardBannerItem(
          id: milestone.id,
          title: milestone.title,
          description: milestone.description,
          icon: milestone.icon,
          tone: .warning,
          onDismiss: () => milestonesDao.markSeen([milestone.id]),
        ),
    ],
    [
      showPersonalProjectNotice,
      showAndroidAppNotice,
      settings,
      availableUpdate,
      updateService,
      milestones,
      milestonesDao,
    ],
  );

  final onDismissAllBanners = useCallback(
    () async {
      if (showPersonalProjectNotice) {
        settings.personalProjectNoticeDismissed.value = true;
      }
      if (showAndroidAppNotice) {
        settings.androidAppNoticeDismissed.value = true;
      }
      if (availableUpdate != null) {
        await updateService?.dismiss();
      }
      if (milestones.isNotEmpty) {
        await milestonesDao.markSeen([for (final milestone in milestones) milestone.id]);
      }
    },
    [
      showPersonalProjectNotice,
      showAndroidAppNotice,
      settings,
      availableUpdate,
      updateService,
      milestonesDao,
      milestones,
    ],
  );

  final ficUpdatesSnapshot = useStream(useMemoized(refreshDao.watchUnseenUpdateFics));
  final ficUpdates = ficUpdatesSnapshot.data ?? const <UnseenUpdateFic>[];

  final onOpenFic = useCallback((String ficId) => context.router.push(DetailsRoute(ficId: ficId)), [
    context,
  ]);

  final onViewAllReading = useCallback(() {
    context.router.navigate(LibraryRoute(status: ReadStatus.reading.value));
  }, [context]);

  final onRefresh = useCallback(() => pullToSync(context), [context]);

  return (
    currentlyReading: currentlyReading,
    shelves: shelves,
    milestoneProgress: milestoneProgress,
    banners: banners,
    ficUpdates: ficUpdates,
    onRefresh: onRefresh,
    onViewAllReading: onViewAllReading,
    onDismissAllBanners: onDismissAllBanners,
    onMarkUpdatesSeen: refreshDao.clearUnseenUpdates,
    onOpenFic: onOpenFic,
  );
}
