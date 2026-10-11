import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('BookAddIcon', () {
    testWidgets('renders base menu_book icon and overlay add icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: BookAddIcon())),
        ),
      );

      expect(find.byType(BookAddIcon), findsOneWidget);
      expect(find.byIcon(M3EIcons.menu_book_rounded), findsOneWidget);
      expect(find.byIcon(M3EIcons.add_rounded), findsOneWidget);
    });

    testWidgets('respects explicit size and custom colors without overflow', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: BookAddIcon(size: 32, color: Colors.red, badgeBackgroundColor: Colors.blue),
            ),
          ),
        ),
      );

      final sizedBox = tester.firstWidget<SizedBox>(
        find.descendant(of: find.byType(BookAddIcon), matching: find.byType(SizedBox)),
      );

      expect(sizedBox.width, 32);
      expect(sizedBox.height, 32);
      expect(tester.takeException(), isNull);
    });
  });
}
