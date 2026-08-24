import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('authenticated router harness boots the app shell', (tester) async {
    await resetTestPreferences();

    final harness = await registerTestAppHarness(currentUser: createTestAppUser(type: .offline));
    addTearDown(harness.dispose);

    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'SmokeRoute',
          path: '/',
          initial: true,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Harness Smoke'))),
        ),
      ],
    );

    await pumpRouterApp(tester, router: router);

    expect(harness.userService.currentUser.value?.isOffline, true);
    expect(harness.database, isA<Database>());
    expect(find.text('Harness Smoke'), findsOneWidget);
  });
}
