import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/settings/settings_screen.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_hero.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_data_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_security_section.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/background_refresh.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/test_harness.dart';

class FakeSyncService extends Fake implements SyncService {
  @override
  final isSyncing = ValueNotifier<bool>(false);

  @override
  final lastSyncAt = ValueNotifier<DateTime?>(DateTime(2026, 10, 7, 12));

  @override
  final lastError = ValueNotifier<String?>(null);
}

class FakeConnectionService extends Fake implements ConnectionService {
  @override
  final isConnected = ValueNotifier<bool>(true);
}

class FakeTrashService extends Fake implements TrashService;

class PasswordUserService extends FakeUserService {
  final updatedPasswords = <String>[];

  @override
  Future<void> updatePassword(String password) async => updatedPasswords.add(password);
}

class FakeMetadataService extends Fake implements MetadataService;

void main() {
  late Database database;
  late FakeSyncService syncService;
  late FakeConnectionService connectionService;
  late FakeAutoSyncService autoSyncService;
  late PasswordUserService userService;
  late Settings settings;
  late ErrorReporter errorReporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    database = createInMemoryDatabase();
    syncService = FakeSyncService();
    connectionService = FakeConnectionService();
    autoSyncService = FakeAutoSyncService();
    userService = PasswordUserService();
    errorReporter = ErrorReporter();
    settings = Settings(
      localAuth: TestLocalAuthentication(true),
      secureStore: TestSecureSettingsStore(),
    );
    await settings.initialize();
    getIt
      ..registerSingleton<Database>(database)
      ..registerSingleton<FicsDao>(database.ficsDao)
      ..registerSingleton<SyncService>(syncService)
      ..registerSingleton<ConnectionService>(connectionService)
      ..registerSingleton<AutoSyncService>(autoSyncService)
      ..registerSingleton<UserService>(userService)
      ..registerSingleton<TrashService>(FakeTrashService())
      ..registerSingleton<Settings>(settings)
      ..registerSingleton<ErrorReporter>(errorReporter)
      ..registerSingleton<RefreshNotifications>(RefreshNotifications(database.refreshDao))
      ..registerSingleton<SweepScheduler>(SweepScheduler(settings))
      ..registerSingleton<FicRefreshService>(
        FicRefreshService(database.ficsDao, database.refreshDao, FakeMetadataService()),
      );
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  Widget createTestWidget() {
    return M3ETheme(
      data: Themes.m3e,
      child: MaterialApp(
        builder: (context, child) => AppNotificationsHost(child: child!),
        home: const Scaffold(body: SettingsScreen()),
      ),
    );
  }

  void setupViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('renders all M3E settings sections for online user', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.byType(M3EAppBar), findsOneWidget);

    expect(find.byType(SettingsAccountHero), findsOneWidget);
    expect(find.text('reader@example.com'), findsOneWidget);
    expect(find.textContaining('Last synced Oct 7, 2026'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);

    expect(find.byType(SettingsIntegrationsSection), findsOneWidget);
    expect(find.text('Integrations'), findsOneWidget);
    expect(find.text('BookFusion'), findsOneWidget);
    expect(find.text('AO3'), findsOneWidget);
    expect(find.text('FanFiction.net'), findsOneWidget);
    expect(find.text('Download stories over 15 chapters'), findsOneWidget);

    expect(find.byType(SettingsDataSection), findsOneWidget);
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('Export library'), findsOneWidget);
    expect(find.text('Import library'), findsOneWidget);

    expect(find.byType(SettingsSecuritySection), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Biometric lock'), findsOneWidget);
    expect(find.byType(M3ESwitch), findsNWidgets(4));
    expect(find.text('About'), findsOneWidget);

    expect(find.byType(SettingsDangerZoneSection), findsOneWidget);
    expect(find.text('Danger zone'), findsOneWidget);
    expect(find.text('Delete library'), findsNWidgets(2));
    expect(find.text('Delete account'), findsNWidgets(2));
  });

  testWidgets('renders properly in offline guest mode', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'offline-guest-id',
      email: '',
      createdAt: DateTime(2025, 2),
      type: UserType.offline,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Local library'), findsOneWidget);
    expect(find.text('Exit guest'), findsOneWidget);
    expect(find.text('Reset local data'), findsOneWidget);
  });

  testWidgets('change password sheet validates then updates the password', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Password'));
    await tester.pumpAndSettle();

    expect(find.text('Update password'), findsNWidgets(2));
    final fields = find.byType(M3ETextFormField);
    await tester.enterText(fields.at(0), 'hunter22');
    await tester.enterText(fields.at(1), 'hunter23');
    await tester.tap(find.widgetWithText(M3EButton, 'Update password'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(userService.updatedPasswords, isEmpty);

    await tester.enterText(fields.at(1), 'hunter22');
    await tester.tap(find.widgetWithText(M3EButton, 'Update password'));
    await tester.pumpAndSettle();

    expect(userService.updatedPasswords, ['hunter22']);
    expect(find.text('Password updated'), findsOneWidget);
  });

  testWidgets('delete account stays disabled until DELETE is typed', (tester) async {
    setupViewport(tester);
    userService.deleteAccountError = Exception('stop before navigating; the harness has no router');
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(M3EButton, 'Delete account'));
    await tester.pumpAndSettle();

    M3EButton confirmButton() =>
        tester.widget<M3EButton>(find.widgetWithText(M3EButton, 'Delete permanently'));
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(find.byType(M3ETextFormField), 'delete');
    await tester.pump();
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(find.byType(M3ETextFormField), 'DELETE');
    await tester.pump();
    expect(confirmButton().onPressed, isNotNull);

    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();

    expect(userService.deleteAccountCalls, 1);
  });

  testWidgets('delete account explains why it is disabled while offline', (tester) async {
    setupViewport(tester);
    connectionService.isConnected.value = false;
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Go online to delete your account'), findsOneWidget);
    expect(find.text('Delete account and synced fics'), findsNothing);
  });

  testWidgets('toggling biometric card updates setting', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(settings.biometricsEnabled.value, false);

    // Tap on the headline text of the card, not just the switch
    await tester.tap(find.text('Biometric lock'));
    await tester.pumpAndSettle();

    expect(settings.biometricsEnabled.value, true);
  });

  testWidgets('tapping BookFusion card opens settings dialog', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Tap on the BookFusion card headline
    await tester.tap(find.text('BookFusion'));
    await tester.pumpAndSettle();

    expect(find.text('Log in at bookfusion.com'), findsOneWidget);
  });

  testWidgets('tapping AO3 card opens settings dialog', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Tap on the AO3 card headline
    await tester.tap(find.text('AO3'));
    await tester.pumpAndSettle();

    expect(find.text('AO3 session'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('tapping the FicHub row toggles the setting', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Also asks FicHub about every link you add'), findsOneWidget);
    expect(settings.fichubEnabled.value, isTrue);
    await tester.tap(find.text('FicHub'));
    await tester.pumpAndSettle();
    expect(settings.fichubEnabled.value, isFalse);

    await tester.tap(find.text('FicHub'));
    await tester.pumpAndSettle();
    expect(settings.fichubEnabled.value, isTrue);
  });

  testWidgets('tapping the parallel fetching row toggles the setting', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(settings.raceSources.value, isTrue);
    await tester.tap(find.text('Fetch from all sources at once'));
    await tester.pumpAndSettle();
    expect(settings.raceSources.value, isFalse);
    expect(find.textContaining('one source at a time'), findsOneWidget);
    expect(find.text('Asks FicHub only when other sources fail'), findsOneWidget);

    await tester.tap(find.text('Fetch from all sources at once'));
    await tester.pumpAndSettle();
    expect(settings.raceSources.value, isTrue);
  });

  testWidgets('tapping the ongoing fics row toggles the setting', (tester) async {
    setupViewport(tester);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(settings.checkOngoingFics.value, isFalse);
    await tester.tap(find.text('Check ongoing fics for updates'));
    await tester.pumpAndSettle();
    expect(settings.checkOngoingFics.value, isTrue);
  });

  testWidgets('check for updates reports when there are no ongoing fics', (tester) async {
    setupViewport(tester);

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Check for updates now'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('No ongoing fics to check'), findsOneWidget);
  });

  testWidgets('tapping FanFiction.net card opens settings dialog', (tester) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('FanFiction.net'));
    await tester.pumpAndSettle();

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('renders check icon without connected text when integrations are configured', (
    tester,
  ) async {
    setupViewport(tester);
    userService.currentUser.value = AppUser(
      id: 'online-user-123',
      email: 'reader@example.com',
      createdAt: DateTime(2025, 1, 15),
      type: UserType.online,
    );
    await settings.saveBookFusionApiKey('bf-key');
    await settings.saveAo3Session('ao3-token');
    await settings.saveFfnSession('ffn-token');

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    final integrations = find.byType(SettingsIntegrationsSection);
    expect(integrations, findsOneWidget);

    expect(
      find.descendant(of: integrations, matching: find.byIcon(M3EIcons.check_circle)),
      findsNWidgets(3),
    );
    expect(find.descendant(of: integrations, matching: find.text('Connected')), findsNothing);
    expect(find.descendant(of: integrations, matching: find.text('Not set')), findsNothing);
  });

  testWidgets('fic count hides chevron tell and still opens word cloud after 5 taps', (
    tester,
  ) async {
    CustomShimmer.disableShimmer = true;
    addTearDown(() => CustomShimmer.disableShimmer = false);
    setupViewport(tester);
    await database.ficsDao.createFic(createTestFicsCompanion(tags: '["Slow Burn"]'));

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    final hero = find.byType(SettingsAccountHero);
    expect(find.descendant(of: hero, matching: find.byIcon(M3EIcons.chevron_right)), findsNothing);

    final ficCount = find.text('1 fics');
    for (var i = 0; i < 4; i++) {
      await tester.tap(ficCount);
      await tester.pump();
      expect(find.text("Your library's tags"), findsNothing);
    }

    await tester.tap(ficCount);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text("Your library's tags"), findsOneWidget);
  });
}
