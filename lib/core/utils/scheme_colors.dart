import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

extension AppSchemeColors on M3EColorScheme {
  Color get pairing => const Color(0xFFD6457F); // design-ok: pairing accent is not in the scheme
  Color get pairingSurface => Color.alphaBlend(pairing.alphaPercent(16), surfaceContainerLow);
  Color get successSurface => Color.alphaBlend(success.alphaPercent(14), surfaceContainerHigh);
  Color get warningSurface => Color.alphaBlend(warning.alphaPercent(40), surfaceContainerLow);
  Color get onWarningSeal => Color.lerp(warning, surface, 0.8)!;

  Color readStatusSurface(ReadStatus status) => switch (status) {
    .reading => primaryContainer,
    .finished => successSurface,
    _ => surfaceContainerLow,
  };

  Color readStatusForeground(ReadStatus status) =>
      status == .reading ? onPrimaryContainer : onSurface;
}
