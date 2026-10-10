import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/details/widgets/details_tags_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders tags and handles tap without overflow on long tags', (tester) async {
    String? tappedTag;
    final longTag = 'A' * 200;

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: DetailsTagsSection(
                  isLoading: false,
                  tags: ['Short', longTag],
                  onTagTapped: (tag) => tappedTag = tag,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Tags (2)'), findsOneWidget);
    expect(find.text('Short'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Short'));
    expect(tappedTag, 'Short');
  });
}
