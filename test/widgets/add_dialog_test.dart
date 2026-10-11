import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/domain/add_dialog.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
  });

  Widget createTestWidget({required Widget child}) {
    return M3ETheme(
      data: Themes.m3e,
      child: MaterialApp(
        home: Scaffold(body: M3ESurface(child: child)),
      ),
    );
  }

  testWidgets('pastes URL from clipboard when paste button is pressed', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      methodCall,
    ) async {
      if (methodCall.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': 'https://archiveofourown.org/works/12345'};
      }
      return null;
    });

    await tester.pumpWidget(createTestWidget(child: const FicAddDialog()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(M3EIcons.content_paste));
    await tester.pumpAndSettle();

    expect(find.text('https://archiveofourown.org/works/12345'), findsOneWidget);
  });

  testWidgets('shows validation error when submitting empty URL', (tester) async {
    await tester.pumpWidget(createTestWidget(child: const FicAddDialog()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Library'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter or paste a story link'), findsOneWidget);
  });

  testWidgets('shows validation error for invalid URL missing scheme', (tester) async {
    await tester.pumpWidget(createTestWidget(child: const FicAddDialog()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(M3ETextField), 'archiveofourown.org/works/123');
    await tester.tap(find.text('Add to Library'));
    await tester.pumpAndSettle();

    expect(find.text('URL must start with http:// or https://'), findsOneWidget);
  });
}
