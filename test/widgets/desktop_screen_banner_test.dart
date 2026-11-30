import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/desktop_screen_banner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildApp() {
    return M3ETheme(
      data: Themes.m3e,
      child: const MaterialApp(
        home: DesktopScreenBanner(child: Scaffold(body: Text('App body'))),
      ),
    );
  }

  testWidgets('hides banner on mobile width and shows it on desktop width', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpWidget(buildApp());
    await tester.pump();
    expect(find.textContaining('FicShelf is best on a mobile screen'), findsNothing);

    tester.view.physicalSize = const Size(1024, 800);
    await tester.pump();
    expect(find.textContaining('FicShelf is best on a mobile screen'), findsOneWidget);

    tester.view.physicalSize = const Size(600, 800);
    await tester.pump();
    expect(find.textContaining('FicShelf is best on a mobile screen'), findsNothing);
  });

  testWidgets('banner can be dismissed on desktop width', (tester) async {
    tester.view.physicalSize = const Size(1024, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildApp());
    await tester.pump();
    expect(find.textContaining('FicShelf is best on a mobile screen'), findsOneWidget);

    await tester.tap(find.byIcon(M3EIcons.close));
    await tester.pump();
    expect(find.textContaining('FicShelf is best on a mobile screen'), findsNothing);
    expect(find.text('App body'), findsOneWidget);
  });
}
