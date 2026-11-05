import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

M3EButtonDecoration buttonColors(Color background, Color foreground) => M3EButtonDecoration(
  backgroundColor: WidgetStateProperty.all(background),
  foregroundColor: WidgetStateProperty.all(foreground),
);
