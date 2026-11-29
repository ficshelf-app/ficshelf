import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/details/widgets/details_sliver_hero.dart';
import 'package:ficshelf/features/download/download_screen.dart';
import 'package:ficshelf/features/download/use_download_controller.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;

  setUp(() {
    CustomShimmer.disableShimmer = true;
    db = createInMemoryDatabase();
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    CustomShimmer.disableShimmer = false;
    await getIt.reset();
    await db.close();
  });

  testWidgets('Hero is enabled when DetailsSliverHero is expanded and disabled when collapsed', (
    tester,
  ) async {
    final fic = createTestFic(id: 'fic-1', title: 'Hero Test');
    final scrollController = ScrollController();

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: scrollController,
              slivers: [
                DetailsSliverHero(
                  isLoading: false,
                  fic: fic,
                  shelves: const [],
                  manageShelves: () {},
                  onOpenSource: (_) async {},
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 1200)),
              ],
            ),
          ),
        ),
      ),
    );

    final expandedMode = tester.widget<HeroMode>(find.byType(HeroMode));
    expect(expandedMode.enabled, isTrue);

    final hero = tester.widget<Hero>(find.byType(Hero));
    expect(hero.tag, downloadCoverHeroTag(fic.id));
    expect(hero.transitionOnUserGestures, isFalse);

    scrollController.jumpTo(180);
    await tester.pump();

    final collapsedMode = tester.widget<HeroMode>(find.byType(HeroMode));
    expect(collapsedMode.enabled, isFalse);
  });

  testWidgets('Details <-> Download share Hero tag and CoverFlightTarget reveals after glide', (
    tester,
  ) async {
    final fic = createTestFic(id: 'fic-glide', title: 'Glide Test');
    final sourceKey = GlobalKey();
    final DownloadControllerState downloadState = (
      fic: null,
      isWorking: false,
      download: null,
      errorMessage: null,
      bookFusionEnabled: false,
      bookFusionStage: null,
      onSave: () async {},
      onShare: () async {},
      onUploadToBookFusion: () async {},
      onRetry: () {},
    );

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => GestureDetector(
                  onTap: () {
                    startCoverFlight(
                      context,
                      fic: fic,
                      coverKey: sourceKey,
                      onOpenRoute: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => Scaffold(
                              body: CustomScrollView(
                                slivers: [
                                  DetailsSliverHero(
                                    isLoading: false,
                                    fic: fic,
                                    shelves: const [],
                                    manageShelves: () {},
                                    onOpenSource: (_) async {},
                                  ),
                                ],
                              ),
                              floatingActionButton: FloatingActionButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          DownloadBody(controller: downloadState, ficId: fic.id),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                  child: KeyedSubtree(
                    key: sourceKey,
                    child: FicCover(fic: fic),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(FicCover));
    await tester.pump();
    await tester.pump();

    final targetFinder = find.byType(CoverFlightTarget);
    expect(targetFinder, findsOneWidget);
    final hiddenOpacity = tester.widget<Opacity>(
      find.descendant(of: targetFinder, matching: find.byType(Opacity)),
    );
    expect(hiddenOpacity.opacity, 0);

    await tester.pumpAndSettle();
    final visibleOpacity = tester.widget<Opacity>(
      find.descendant(of: targetFinder, matching: find.byType(Opacity)),
    );
    expect(visibleOpacity.opacity, 1);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(DownloadBody), findsOneWidget);
    final downloadHero = tester.widget<Hero>(
      find.descendant(of: find.byType(DownloadBody), matching: find.byType(Hero)),
    );
    expect(downloadHero.tag, downloadCoverHeroTag(fic.id));
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(DownloadBody))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(DetailsSliverHero), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
