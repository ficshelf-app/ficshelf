import 'package:ficshelf/core/utils/button_colors.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

M3EButtonDecoration destructiveFilled(M3EColorScheme scheme) =>
    buttonColors(scheme.error, scheme.onError);

M3EButtonDecoration destructiveTonal(M3EColorScheme scheme) =>
    buttonColors(scheme.errorContainer, scheme.onErrorContainer);
