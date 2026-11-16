import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/features/library/widgets/library_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/test_harness.dart';

void main() {
  Future<void> pumpItem(WidgetTester tester, {RefreshUpdate? update}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LibraryItem(fic: createTestFic(), position: .single, update: update),
        ),
      ),
    );
  }

  testWidgets('shows a badge for an unseen update', (tester) async {
    await pumpItem(tester, update: .newChapters);

    expect(find.text('NEW CHAPTERS'), findsOneWidget);
    expect(find.text('UNREAD'), findsOneWidget);
  });

  testWidgets('shows no badge without an update', (tester) async {
    await pumpItem(tester);

    expect(find.text('NEW CHAPTERS'), findsNothing);
    expect(find.text('COMPLETED'), findsNothing);
  });
}
