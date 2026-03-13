import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';
import 'support/route_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await resetTestPreferences();
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });

  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });

  group('TrashScreen', () {
    testWidgets('shows the empty state when there are no deleted fics', (tester) async {
      final deps = await registerTrashRouteDeps(currentUser: createTestAppUser(type: .offline));
      addTearDown(deps.dispose);

      await pumpRoute(tester, buildTrashRouter(), settleFor: const Duration(milliseconds: 600));

      expect(find.text('Trash is empty'), findsOneWidget);
    });

    testWidgets('restores a deleted fic for offline users', (tester) async {
      final deps = await registerTrashRouteDeps(currentUser: createTestAppUser(type: .offline));
      addTearDown(deps.dispose);

      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-1', title: 'Deleted Fic', isDeleted: true),
      );

      await pumpRoute(tester, buildTrashRouter(), settleFor: const Duration(milliseconds: 600));

      await tester.tap(find.byTooltip('Restore'));
      await tester.pump(const Duration(milliseconds: 300));
      await settleFrames(tester);

      final fic = await deps.harness.database.ficsDao.queryFic('deleted-1').getSingle();
      expect(fic.isDeleted, false);
      expect(deps.haptics.mediumCount, 1);
    });

    testWidgets('permanently deletes a fic through SyncService for online users', (tester) async {
      final deps = await registerTrashRouteDeps(currentUser: createTestAppUser(type: .online));
      addTearDown(deps.dispose);

      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-2', title: 'Remote Deleted Fic', isDeleted: true),
      );

      await pumpRoute(tester, buildTrashRouter(), settleFor: const Duration(milliseconds: 600));

      await tester.tap(find.byTooltip('Permanently Delete'));
      await tester.pump();
      await tapPrimaryDialogAction(tester, 'Delete Permanently');
      await tester.pump(const Duration(milliseconds: 400));

      expect(deps.syncService.permanentlyDeleteFicCalls, 1);
      expect(await deps.harness.database.ficsDao.queryFic('deleted-2').getSingleOrNull(), null);
      expect(deps.haptics.heavyCount, 1);
    });

    testWidgets('restores all deleted fics in a batch', (tester) async {
      final deps = await registerTrashRouteDeps(currentUser: createTestAppUser(type: .offline));
      addTearDown(deps.dispose);

      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-a', title: 'Deleted A', isDeleted: true),
      );
      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-b', title: 'Deleted B', isDeleted: true),
      );

      await pumpRoute(tester, buildTrashRouter(), settleFor: const Duration(milliseconds: 600));

      await tester.tap(find.widgetWithText(FilledButton, 'Restore All').first);
      await tester.pump();
      await tapPrimaryDialogAction(tester, 'Restore All');
      await tester.pump(const Duration(milliseconds: 400));

      final deleted = await deps.harness.database.ficsDao.queryDeleted().get();
      expect(deleted, isEmpty);
      expect(deps.haptics.mediumCount, 1);
    });

    testWidgets('clears all deleted fics through SyncService for online users', (tester) async {
      final deps = await registerTrashRouteDeps(currentUser: createTestAppUser(type: .online));
      addTearDown(deps.dispose);

      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-c', title: 'Deleted C', isDeleted: true),
      );
      await deps.harness.database.ficsDao.createFic(
        createTestFicsCompanion(id: 'deleted-d', title: 'Deleted D', isDeleted: true),
      );

      await pumpRoute(tester, buildTrashRouter(), settleFor: const Duration(milliseconds: 600));

      await tester.tap(find.widgetWithText(FilledButton, 'Clear All').first);
      await tester.pump();
      await tapPrimaryDialogAction(tester, 'Clear Everything');
      await tester.pump(const Duration(milliseconds: 400));

      expect(deps.syncService.permanentlyDeleteAllDeletedCalls, 1);
      expect(await deps.harness.database.ficsDao.queryDeleted().get(), isEmpty);
      expect(deps.haptics.heavyCount, 1);
    });
  });
}
