import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/pairing_chip.dart';
import 'package:ficshelf/features/details/widgets/details_tag_cloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpCloud(WidgetTester tester, {void Function(String)? onTagTapped}) =>
      tester.pumpWidget(
        M3ETheme(
          data: Themes.m3e,
          child: MaterialApp(
            home: Scaffold(
              body: DetailsTagCloud(
                isLoading: false,
                tags: const ['Angst'],
                pairings: const ['Harry P./Hermione G.'],
                fandoms: const ['Harry Potter'],
                characters: const ['Luna L.'],
                onTagTapped: onTagTapped ?? (_) {},
              ),
            ),
          ),
        ),
      );

  testWidgets('pairings render as heart chips as tall as ordinary tags', (tester) async {
    await pumpCloud(tester);

    expect(find.byType(PairingChip), findsOneWidget);
    expect(find.byIcon(M3EIcons.favorite), findsOneWidget);
    expect(
      tester.getSize(find.byType(PairingChip)).height,
      tester.getSize(find.widgetWithText(M3EChip, 'Angst')).height,
    );
  });

  testWidgets('fandoms, pairings, characters and tags show in that order', (tester) async {
    await pumpCloud(tester);

    final labels = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data);
    expect(labels.where(['Harry Potter', 'Harry P./Hermione G.', 'Luna L.', 'Angst'].contains), [
      'Harry Potter',
      'Harry P./Hermione G.',
      'Luna L.',
      'Angst',
    ]);
    expect(find.byIcon(M3EIcons.auto_stories_rounded), findsOneWidget);
    expect(find.byIcon(M3EIcons.person_rounded), findsOneWidget);
  });

  testWidgets('tapping a pairing reports its label', (tester) async {
    final tapped = <String>[];
    await pumpCloud(tester, onTagTapped: tapped.add);

    await tester.tap(find.byType(PairingChip));

    expect(tapped, ['Harry P./Hermione G.']);
  });
}
