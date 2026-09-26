// `isNull` collides with matcher's; only `Value` is needed from drift here.
import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;
  late ShelvesDao dao;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.shelvesDao;
    getIt.registerSingleton<ShelvesDao>(dao);
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  Future<void> pump(WidgetTester tester, List<String> selected) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: ShelfSelectionFormField(
                  initialSelectedShelfIds: selected,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // `pumpAndSettle` never settles here: the M3E text field runs continuous
    // expressive motion. Fixed pumps advance the drift watch stream instead.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('empty state renders the placeholder without overflowing', (tester) async {
    await pump(tester, const []);
    expect(find.text('Select shelves...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // A single-line text field cannot hold an arbitrary number of shelf chips,
  // so several selections must grow the field rather than clip or overflow.
  testWidgets('many selected shelves grow the field instead of overflowing', (tester) async {
    const names = ['Alpha', 'Beta', 'Gamma', 'Delta', 'Epsilon', 'Zeta'];
    final ids = <String>[];
    for (final name in names) {
      final shelf = await dao.createShelf(
        createTestShelfCompanion(name: name, color: const Value('red'), icon: const Value('star')),
      );
      ids.add(shelf.id);
    }

    await pump(tester, ids);

    for (final name in names) {
      expect(find.text(name), findsOneWidget, reason: 'chip "$name" should render');
    }
    expect(tester.takeException(), isNull);

    final size = tester.getSize(find.byType(ShelfSelectionFormField));
    expect(
      size.height,
      greaterThan(56),
      reason: 'field should grow past the single-line 56px minimum to fit the chips',
    );
  });
}
