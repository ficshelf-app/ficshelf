import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/settings/about_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders contact email and launches mailto link on tap', (tester) async {
    final launchedUrls = <String>[];
    const methodChannel = MethodChannel('plugins.flutter.io/url_launcher');
    const pigeonChannel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.url_launcher_linux.UrlLauncherApi.launchUrl',
      StandardMessageCodec(),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(methodChannel, (call) async {
        if (call.method == 'launch' || call.method == 'launchUrl') {
          final args = call.arguments as Map<dynamic, dynamic>;
          launchedUrls.add(args['url'] as String);
          return true;
        }
        return false;
      })
      ..setMockDecodedMessageHandler(pigeonChannel, (message) async {
        final args = message! as List<Object?>;
        launchedUrls.add(args.first! as String);
        return <Object?>[null];
      });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(methodChannel, null)
        ..setMockDecodedMessageHandler(pigeonChannel, null),
    );

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: const MaterialApp(home: AboutScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('contact@ficshelf.app'), findsOneWidget);

    await tester.ensureVisible(find.text('contact@ficshelf.app'));
    await tester.tap(find.text('contact@ficshelf.app'));
    await tester.pump();

    expect(launchedUrls, ['mailto:contact@ficshelf.app']);
  });
}
