import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/edit/widgets/tag_list_form_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget harness(Widget child) {
    return M3ETheme(
      data: Themes.m3e,
      autoTheming: true,
      dynamicColoring: true,
      child: MaterialApp(
        home: Scaffold(
          body: Column(mainAxisSize: .min, children: [child]),
        ),
      ),
    );
  }

  testWidgets('clearable field matches the height of a regular field', (tester) async {
    final controller = TextEditingController(text: 'some text');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      harness(M3ETextFormField(controller: controller, label: 'Title', showClearButton: true)),
    );
    final clearableHeight = tester.getSize(find.byType(M3ETextField)).height;

    await tester.pumpWidget(
      harness(M3ETextFormField(controller: TextEditingController(), label: 'Title')),
    );
    final regularHeight = tester.getSize(find.byType(M3ETextField)).height;

    // The native clear button affordance in the trailing slot must not inflate the field height.
    expect(clearableHeight, regularHeight);
  });

  testWidgets('password field matches the height of a regular field', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      harness(
        M3ETextFormField(
          controller: controller,
          label: 'Password',
          obscureText: true,
          showPasswordToggle: true,
        ),
      ),
    );
    final passwordHeight = tester.getSize(find.byType(M3ETextField)).height;

    await tester.pumpWidget(
      harness(M3ETextFormField(controller: TextEditingController(), label: 'Password')),
    );
    final regularHeight = tester.getSize(find.byType(M3ETextField)).height;

    expect(passwordHeight, regularHeight);
  });

  testWidgets('tag input matches the height of a regular field', (tester) async {
    await tester.pumpWidget(
      harness(
        TagListFormField(
          labelText: 'Tags',
          helperText: 'Add tags',
          initialTags: const [],
          onChanged: (_) {},
        ),
      ),
    );
    final tagHeight = tester.getSize(find.byType(M3ETextField)).height;

    await tester.pumpWidget(
      harness(
        // The tag input always shows its supporting text, so compare against
        // a regular field with the same helper row for a fair height check.
        M3ETextFormField(
          controller: TextEditingController(),
          label: 'Tags',
          supportingText: 'Add tags',
        ),
      ),
    );
    final regularHeight = tester.getSize(find.byType(M3ETextField)).height;

    expect(tagHeight, regularHeight);
  });
}
