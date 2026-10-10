import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/settings/widgets/integration_settings_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

void main() {
  late Settings settings;
  late TestSecureSettingsStore secureStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    secureStore = TestSecureSettingsStore();
    settings = Settings(localAuth: TestLocalAuthentication(true), secureStore: secureStore);
    await settings.initialize();
  });

  Widget createTestApp({required WidgetBuilder builder}) {
    return M3ETheme(
      data: Themes.m3e,
      child: MaterialApp(
        home: Scaffold(body: Builder(builder: builder)),
      ),
    );
  }

  group('BookFusion Settings Sheet', () {
    testWidgets('renders bottom sheet when disconnected and saves API key', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showBookFusionSettingsDialog(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('BookFusion'), findsOneWidget);
      expect(find.text('Enter your BookFusion API key to upload EPUBs.'), findsOneWidget);
      expect(find.text('Log in at bookfusion.com'), findsOneWidget);
      expect(find.text('Navigate to Settings → API & Integrations'), findsOneWidget);
      expect(find.text('Copy your personal API key and paste below'), findsOneWidget);

      expect(find.text('Cancel'), findsNothing);
      expect(find.byIcon(M3EIcons.close), findsNothing);

      await tester.enterText(find.byType(M3ETextFormField), 'bf-test-key-12345');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(settings.hasBookFusionApiKey.value, isTrue);
      expect(await settings.readBookFusionApiKey(), 'bf-test-key-12345');
    });

    testWidgets('renders connected summary when configured and can change key or clear', (
      tester,
    ) async {
      await settings.saveBookFusionApiKey('existing-key');

      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showBookFusionSettingsDialog(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Connected & Active'), findsOneWidget);
      expect(find.text('EPUB uploads to BookFusion are active on this device.'), findsOneWidget);
      expect(find.text('Change Key'), findsOneWidget);
      expect(find.text('Clear API Key'), findsOneWidget);

      expect(find.byType(M3ETextFormField), findsNothing);
      expect(find.text('Save'), findsNothing);

      await tester.tap(find.text('Change Key'));
      await tester.pumpAndSettle();

      expect(find.byType(M3ETextFormField), findsOneWidget);
      expect(find.text('Log in at bookfusion.com'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(M3ETextFormField), findsNothing);
      expect(find.text('Connected & Active'), findsOneWidget);

      await tester.tap(find.text('Clear API Key'));
      await tester.pumpAndSettle();

      expect(settings.hasBookFusionApiKey.value, isFalse);
      expect(await settings.readBookFusionApiKey(), isNull);
    });
  });

  group('AO3 Session Settings Sheet', () {
    testWidgets('renders bottom sheet when unconfigured and saves session token', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showAo3SessionSettingsDialog(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('AO3 Session'), findsOneWidget);
      expect(find.text('Enter your AO3 session token to fetch restricted works.'), findsOneWidget);
      expect(find.text('Log in at archiveofourown.org in your browser'), findsOneWidget);

      expect(find.text('Cancel'), findsNothing);
      expect(find.byIcon(M3EIcons.close), findsNothing);

      await tester.enterText(find.byType(M3ETextFormField), 'session-token-xyz');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(settings.hasAo3SessionToken.value, isTrue);
      expect(await settings.readAo3Session(), 'session-token-xyz');
    });

    testWidgets('renders connected summary when configured and can change token or clear', (
      tester,
    ) async {
      await settings.saveAo3Session('existing-token');

      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showAo3SessionSettingsDialog(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Connected & Active'), findsOneWidget);
      expect(find.text('Restricted works access on AO3 is active on this device.'), findsOneWidget);
      expect(find.text('Change Token'), findsOneWidget);
      expect(find.text('Clear Session'), findsOneWidget);
      expect(find.byType(M3ETextFormField), findsNothing);

      await tester.tap(find.text('Change Token'));
      await tester.pumpAndSettle();

      expect(find.byType(M3ETextFormField), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      await tester.enterText(find.byType(M3ETextFormField), 'new-ao3-token');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(await settings.readAo3Session(), 'new-ao3-token');
    });
  });
}
