import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:flutter/material.dart' as mf;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('flutter-material widgets and material_ui widgets both find localizations', (tester) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        autoTheming: true,
        dynamicColoring: true,
        child: MaterialApp(
          theme: Themes.light,
          darkTheme: Themes.dark,
          themeMode: ThemeMode.system,
          builder: (context, child) {
            final brightness = MediaQuery.platformBrightnessOf(context);
            return mf.Localizations(
              locale: mf.Localizations.maybeLocaleOf(context) ?? const mf.Locale('en'),
              delegates: const [
                mf.DefaultMaterialLocalizations.delegate,
                mf.DefaultWidgetsLocalizations.delegate,
                DefaultMaterialLocalizations.delegate,
                DefaultCupertinoLocalizations.delegate,
              ],
              child: mf.Theme(
                data: Themes.legacyTheme(brightness),
                child: child!,
              ),
            );
          },
          home: Scaffold(
            drawer: const Drawer(child: Text('drawer')),
            body: RefreshIndicator(
              onRefresh: () async {},
              child: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Text('body'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
