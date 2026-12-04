import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('drawer button in a nested screen scaffold opens the shell drawer', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            drawer: const Drawer(child: Text('Shell drawer')),
            body: Builder(
              builder: (context) => Scaffold(
                appBar: AppBar(leading: shellDrawerLeading(context)),
                drawer: const Drawer(child: Text('Screen drawer')),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(M3EIcons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Shell drawer'), findsOneWidget);
    expect(find.text('Screen drawer'), findsNothing);
  });
}
