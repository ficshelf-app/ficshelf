import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/fields/m3e_text_form_field_ex.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('per-keystroke IME input preserves the cursor position', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        autoTheming: true,
        dynamicColoring: true,
        child: MaterialApp(
          home: Scaffold(
            body: M3ETextFormFieldEx(controller: controller, label: 'Email'),
          ),
        ),
      ),
    );

    await tester.showKeyboard(find.byType(EditableText));

    // Simulate the platform IME: each keystroke sends the accumulated text
    // with the cursor after the inserted character (composing, as on macOS).
    var value = const TextEditingValue(text: '');
    for (final ch in 'abc'.split('')) {
      value = TextEditingValue(
        text: value.text + ch,
        selection: TextSelection.collapsed(offset: value.text.length + 1),
        composing: TextRange(start: value.text.length, end: value.text.length + 1),
      );
      tester.testTextInput.updateEditingValue(value);
      await tester.pump();

      expect(controller.text, value.text, reason: 'after typing "$ch"');
      expect(
        controller.selection.baseOffset,
        value.text.length,
        reason:
            'cursor must stay after the typed character "$ch" '
            '(a clobbered selection makes the next char insert at position 0, '
            'producing reversed input)',
      );
    }

    expect(controller.text, 'abc');
  });
}
