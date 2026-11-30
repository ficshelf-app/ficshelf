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
                tags: const ['Harry P.', 'Angst'],
                pairings: const ['Harry P./Hermione G.'],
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

  testWidgets('tapping a pairing reports its label', (tester) async {
    final tapped = <String>[];
    await pumpCloud(tester, onTagTapped: tapped.add);

    await tester.tap(find.byType(PairingChip));

    expect(tapped, ['Harry P./Hermione G.']);
  });
}
