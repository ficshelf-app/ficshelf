import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

M3EButtonDecoration destructiveFilled(M3EColorScheme scheme) => M3EButtonDecoration(
  backgroundColor: WidgetStateProperty.all(scheme.error),
  foregroundColor: WidgetStateProperty.all(scheme.onError),
);

M3EButtonDecoration destructiveTonal(M3EColorScheme scheme) => M3EButtonDecoration(
  backgroundColor: WidgetStateProperty.all(scheme.errorContainer),
  foregroundColor: WidgetStateProperty.all(scheme.onErrorContainer),
);
