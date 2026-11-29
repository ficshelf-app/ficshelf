import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/settings/widgets/ao3_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/bookfusion_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/ffn_settings_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_metadata_service.dart';
import '../support/test_harness.dart';

class _FakeFicfetch extends FicfetchClient {
  new([this.loginError]) : super(MockClient((_) async => http.Response('', 500)));
  final Exception? loginError;

  @override
  Future<String> loginFfn({required String email, required String password}) async {
    if (loginError != null) throw loginError!;
    return 'tok-$email';
  }
}

void main() {
  late Settings settings;
  late TestSecureSettingsStore secureStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    secureStore = TestSecureSettingsStore();
    settings = Settings(localAuth: TestLocalAuthentication(true), secureStore: secureStore);
    await settings.initialize();
    getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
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
            onPressed: () => showBookFusionSettingsSheet(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('BookFusion'), findsOneWidget);
      expect(find.text('Where do I find my key?'), findsOneWidget);
      expect(find.text('Log in at bookfusion.com'), findsOneWidget);
      expect(find.text('Navigate to Settings → API & Integrations'), findsOneWidget);
      expect(find.text('Copy your personal API key and paste below'), findsOneWidget);
      await tester.enterText(find.byType(M3ETextFormField), 'bf-test-key-12345');
      await tester.tap(find.text('Save key'));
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
            onPressed: () => showBookFusionSettingsSheet(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('EPUB uploads to BookFusion are active on this device.'), findsOneWidget);
      expect(find.text('Change key'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);

      expect(find.byType(M3ETextFormField), findsNothing);
      expect(find.text('Save key'), findsNothing);

      await tester.tap(find.text('Change key'));
      await tester.pumpAndSettle();

      expect(find.byType(M3ETextFormField), findsOneWidget);
      expect(find.text('Where do I find my key?'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Save key'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(M3ETextFormField), findsNothing);
      expect(find.text('Connected'), findsOneWidget);

      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('Disconnect BookFusion?'), findsOneWidget);
      expect(settings.hasBookFusionApiKey.value, isTrue);

      await tester.tap(find.text('Disconnect').last);
      await tester.pumpAndSettle();

      expect(settings.hasBookFusionApiKey.value, isFalse);
      expect(await settings.readBookFusionApiKey(), isNull);
    });
  });

  group('AO3 Session Settings Sheet', () {
    testWidgets('renders bottom sheet when unconfigured and can save session token', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showAo3SessionSettingsSheet(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('AO3 session'), findsOneWidget);
      expect(find.text('AO3 account'), findsWidgets);
      expect(find.text('Session token'), findsWidgets);

      // Switch to manual token tab
      await tester.tap(find.text('Session token').first);
      await tester.pumpAndSettle();

      expect(find.text('Log in at archiveofourown.org in your browser'), findsOneWidget);
      await tester.enterText(find.byType(M3ETextFormField), 'session-token-xyz');
      await tester.tap(find.text('Save token'));
      await tester.pumpAndSettle();

      expect(settings.hasAo3SessionToken.value, isTrue);
      expect(await settings.readAo3Session(), 'session-token-xyz');
    });

    testWidgets('renders account login by default and saves credentials', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showAo3SessionSettingsSheet(
              context,
              settings,
              metadataService: MetadataService(settings, FakeFicfetchClient()),
            ),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(AutofillGroup), findsOneWidget);

      final textFields = find.byType(M3ETextFormField);
      expect(textFields, findsNWidgets(2));

      await tester.enterText(textFields.at(0), 'my_ao3_user');
      await tester.enterText(textFields.at(1), 'my_ao3_pass');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(settings.hasAo3Credentials.value, isTrue);
      expect(settings.hasAo3SessionToken.value, isTrue);
      expect(settings.ao3Username.value, 'my_ao3_user');
      final creds = await settings.readAo3Credentials();
      expect(creds?.username, 'my_ao3_user');
      expect(creds?.password, 'my_ao3_pass');
    });

    testWidgets('renders auto-renew active badge when configured with credentials', (tester) async {
      await settings.saveAo3Credentials(username: 'reader1', password: 'pw');
      await settings.saveAo3Session('token-123', 'reader1');

      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () => showAo3SessionSettingsSheet(context, settings),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Auto-renew active'), findsOneWidget);
      expect(find.textContaining('Connected as @reader1'), findsOneWidget);
      expect(find.text('Change account'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
    });

    testWidgets(
      'renders connected summary when configured with token and can change token or clear',
      (tester) async {
        await settings.saveAo3Session('existing-token');

        await tester.pumpWidget(
          createTestApp(
            builder: (context) => ElevatedButton(
              onPressed: () => showAo3SessionSettingsSheet(context, settings),
              child: const Text('Open'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.text('Connected'), findsOneWidget);
        expect(
          find.text('Restricted works access on AO3 is active on this device.'),
          findsOneWidget,
        );
        expect(find.text('Change token'), findsOneWidget);
        expect(find.text('Disconnect'), findsOneWidget);
        expect(find.byType(M3ETextFormField), findsNothing);

        await tester.tap(find.text('Change token'));
        await tester.pumpAndSettle();

        expect(find.text('Session token'), findsWidgets);
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Save token'), findsOneWidget);

        await tester.enterText(find.byType(M3ETextFormField), 'new-ao3-token');
        await tester.tap(find.text('Save token'));
        await tester.pumpAndSettle();

        expect(await settings.readAo3Session(), 'new-ao3-token');
      },
    );
  });

  group('FanFiction.net Settings Sheet', () {
    Future<void> openSheet(WidgetTester tester, [Exception? loginError]) async {
      final service = MetadataService(settings, _FakeFicfetch(loginError));
      await tester.pumpWidget(
        createTestApp(
          builder: (context) => ElevatedButton(
            onPressed: () =>
                showFfnSessionSettingsSheet(context, settings, metadataService: service),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('logs in with email and password and stores the session', (tester) async {
      await openSheet(tester);

      expect(find.text('FanFiction.net'), findsOneWidget);
      expect(find.byType(AutofillGroup), findsOneWidget);
      final fields = find.byType(M3ETextFormField);
      expect(fields, findsNWidgets(2));

      await tester.enterText(fields.at(0), 'me@example.com');
      await tester.enterText(fields.at(1), ' hunter2 ');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(settings.hasFfnSession.value, isTrue);
      expect(settings.ffnAccount.value, 'me@example.com');
      expect(find.text('Connected to FanFiction.net as me@example.com'), findsOneWidget);
      expect(await settings.readFfnSession(), 'tok-me@example.com');
      expect(await settings.readFfnCredentials(), (email: 'me@example.com', password: ' hunter2 '));
    });

    testWidgets('stores nothing and stays open when the login is rejected', (tester) async {
      await openSheet(tester, const AuthFailedError('Login failed: Login error'));

      final fields = find.byType(M3ETextFormField);
      await tester.enterText(fields.at(0), 'me@example.com');
      await tester.enterText(fields.at(1), 'wrong');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(settings.hasFfnSession.value, isFalse);
      expect(await settings.readFfnCredentials(), isNull);
      expect(find.text('Log in'), findsOneWidget);
    });

    testWidgets('shows the connected summary and disconnects', (tester) async {
      await settings.saveFfnCredentials(email: 'me@example.com', password: 'pw');
      await settings.saveFfnSession('token');
      await openSheet(tester);

      expect(find.text('Connected'), findsOneWidget);
      expect(find.textContaining('Connected as me@example.com.'), findsOneWidget);
      expect(find.text('Change account'), findsOneWidget);
      expect(find.byType(M3ETextFormField), findsNothing);

      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('Disconnect FanFiction.net?'), findsOneWidget);
      await tester.tap(find.text('Disconnect').last);
      await tester.pumpAndSettle();

      expect(settings.hasFfnSession.value, isFalse);
      expect(await settings.readFfnCredentials(), isNull);
    });
  });
}
