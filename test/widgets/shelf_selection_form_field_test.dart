// `isNull` collides with matcher's; only `Value` is needed from drift here.
import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_3_expressive/components/text_fields/components/m3e_text_field_label.dart';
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

  Future<void> pump(
    WidgetTester tester,
    List<String> selected, {
    ValueChanged<List<String>>? onChanged,
  }) async {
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
                  onChanged: onChanged ?? (_) {},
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

  testWidgets('empty state renders the resting label without overflowing', (tester) async {
    await pump(tester, const []);
    expect(find.text('Shelves'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final labelWidget = tester.widget<M3ETextFieldLabel>(find.byType(M3ETextFieldLabel));
    expect(
      labelWidget.progress,
      0,
      reason: 'label should rest in input when no shelves are selected',
    );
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
    expect(find.byType(M3EChip), findsNWidgets(names.length));
    expect(tester.takeException(), isNull);

    final size = tester.getSize(find.byType(ShelfSelectionFormField));
    expect(
      size.height,
      greaterThan(56),
      reason: 'field should grow past the single-line 56px minimum to fit the chips',
    );
  });

  testWidgets('tapping delete icon on shelf chip removes it and calls onChanged', (tester) async {
    final shelf1 = await dao.createShelf(
      createTestShelfCompanion(
        name: 'Favorites',
        color: const Value('blue'),
        icon: const Value('heart'),
      ),
    );
    final shelf2 = await dao.createShelf(
      createTestShelfCompanion(
        name: 'Read Later',
        color: const Value('gold'),
        icon: const Value('bookmark'),
      ),
    );

    List<String>? changedIds;
    await pump(tester, [shelf1.id, shelf2.id], onChanged: (ids) => changedIds = ids);

    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Read Later'), findsOneWidget);
    expect(find.byType(M3EChip), findsNWidgets(2));

    // Tap the delete icon on the Favorites chip
    final deleteIcons = find.byIcon(M3EIcons.close);
    expect(deleteIcons, findsNWidgets(2));
    await tester.tap(deleteIcons.first);
    await tester.pump();

    expect(changedIds, [shelf2.id]);
    expect(find.text('Favorites'), findsNothing);
    expect(find.text('Read Later'), findsOneWidget);
    expect(find.byType(M3EChip), findsOneWidget);
  });
}
