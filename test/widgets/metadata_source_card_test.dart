import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/details/widgets/metadata_source_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  testWidgets('MetadataSourceCard renders long URL without overflowing', (tester) async {
    String? openedUrl;
    final fic = createTestFic(
      source: 'https://www.fanfiction.net/s/12879819/1/Proud-Parents',
    );

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: MetadataSourceCard(
                  fic: fic,
                  onOpenSource: (url) async {
                    openedUrl = url;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Source'), findsOneWidget);
    expect(find.text('https://www.fanfiction.net/s/12879819/1/Proud-Parents'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(MetadataSourceCard));
    expect(openedUrl, 'https://www.fanfiction.net/s/12879819/1/Proud-Parents');
  });
}

