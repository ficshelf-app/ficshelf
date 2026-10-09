import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/domain/add_dialog.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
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

  test('detectArchivePlatform recognizes major fanfiction websites', () {
    expect(
      FicAddDialog.detectArchivePlatform('https://archiveofourown.org/works/12345'),
      'Archive of Our Own',
    );
    expect(
      FicAddDialog.detectArchivePlatform('https://www.fanfiction.net/s/54321'),
      'FanFiction.net',
    );
    expect(
      FicAddDialog.detectArchivePlatform('https://www.siye.co.uk/viewstory.php?sid=123'),
      'SIYE',
    );
    expect(FicAddDialog.detectArchivePlatform('https://github.com'), isNull);
  });

  testWidgets('renders FicAddDialog in dialog mode with M3E components', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createTestWidget(child: const FicAddDialog(isSheet: false)));
    await tester.pumpAndSettle();

    expect(find.byType(M3EDialog), findsOneWidget);
    expect(find.text('Add Fanfiction'), findsOneWidget);
    expect(find.text('Paste a link to import metadata and chapters automatically'), findsOneWidget);
    expect(find.text('Story URL'), findsOneWidget);
    expect(find.text('Supported:'), findsOneWidget);
    expect(find.text('AO3'), findsOneWidget);
    expect(find.text('FFN'), findsOneWidget);
    expect(find.text('Enter Manually'), findsOneWidget);
    expect(find.text('Add to Library'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
  });

  testWidgets('shows validation error when submitting empty URL', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createTestWidget(child: const FicAddDialog(isSheet: false)));
    await tester.pumpAndSettle();

    // Tap Add to Library button without typing
    await tester.tap(find.text('Add to Library'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter or paste a story link'), findsOneWidget);
  });

  testWidgets('shows validation error for invalid URL missing scheme', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createTestWidget(child: const FicAddDialog(isSheet: false)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(M3ETextField), 'archiveofourown.org/works/123');
    await tester.tap(find.text('Add to Library'));
    await tester.pumpAndSettle();

    expect(find.text('URL must start with http:// or https://'), findsOneWidget);
  });

  testWidgets('renders FicAddDialog in sheet mode', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createTestWidget(child: const FicAddDialog(isSheet: true)));
    await tester.pumpAndSettle();

    expect(find.text('Add Fanfiction'), findsOneWidget);
    expect(find.text('Import via link or enter details manually'), findsOneWidget);
    expect(find.text('Enter Manually'), findsOneWidget);
    expect(find.text('Add to Library'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('For offline EPUBs, untracked archives, or custom notes'), findsNothing);
  });
}
