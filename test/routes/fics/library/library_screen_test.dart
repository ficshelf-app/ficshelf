import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/fics/library/library_screen.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../helpers/test_helpers.dart';
import 'library_screen_test.mocks.dart';

@GenerateMocks([ErrorReporter, ShelfService])
void main() {
  late Database db;
  late FicsDao dao;
  late MockErrorReporter mockErrorReporter;
  late MockShelfService mockShelfService;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.ficsDao;
    mockErrorReporter = MockErrorReporter();
    mockShelfService = MockShelfService();

    getIt.registerSingleton<FicsDao>(dao);
    getIt.registerSingleton<ErrorReporter>(mockErrorReporter);
    getIt.registerSingleton<ShelfService>(mockShelfService);

    when(mockShelfService.watchShelves()).thenAnswer((_) => db.shelvesDao.select(db.shelvesDao.shelves));
    when(mockShelfService.ensureDefaultShelves()).thenAnswer((_) async {});
    
    Animate.restartOnHotReload = true;
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  Widget createWidget({
    String? q,
    String? status,
    int? wordsMin,
    int? wordsMax,
  }) {
    return MaterialApp(
      home: LibraryScreen(
        q: q,
        status: status,
        wordsMin: wordsMin,
        wordsMax: wordsMax,
      ),
    );
  }

  testWidgets('renders primary buttons: Shelves, Filters, Sort', (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidget());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5)); // Allow timers to expire

    expect(find.text('Shelves'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Sort'), findsOneWidget);
  });

  testWidgets('displays active filter badge when filters are present', (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      createWidget(
        status: 'finished',
        wordsMin: 50000,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5)); // Allow timers to expire

    // Filters button should have a badge with count 2
    expect(find.text('2'), findsOneWidget);
  });
}
