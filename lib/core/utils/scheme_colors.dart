import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

extension AppSchemeColors on M3EColorScheme {
  Color get successSurface => Color.alphaBlend(success.alphaPercent(14), surfaceContainerHigh);
  Color get warningSurface => Color.alphaBlend(warning.alphaPercent(40), surfaceContainerLow);
  Color get onSuccessSeal => Color.lerp(success, surface, 0.8)!;
  Color get onWarningSeal => Color.lerp(warning, surface, 0.8)!;

  Color readStatusSurface(ReadStatus status) => switch (status) {
    .reading => primaryContainer,
    .finished => successSurface,
    _ => surfaceContainerLow,
  };

  Color readStatusForeground(ReadStatus status) =>
      status == .reading ? onPrimaryContainer : onSurface;
}
