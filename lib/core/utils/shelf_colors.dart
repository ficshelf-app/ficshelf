import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfColors {
  static const Map<String, Color> shelfColors = {
    'red': Color(0xFFBA3C3C),
    'blue': Color(0xFF2B5B84),
    'green': Color(0xFF3B6846),
    'yellow': Color(0xFFB57C1E),
    'orange': Color(0xFFA85122),
    'purple': Color(0xFF764E87),
    'pink': Color(0xFF9E4868),
    'grey': Color(0xFF5A6065),
    'pine': Color(0xFF285C56),
  };

  static Color? parseColor(String? colorName) {
    if (colorName == null) return null;
    final name = colorName.toLowerCase();
    if (name == 'gray') return shelfColors['grey'];
    return shelfColors[name];
  }

  static Color of(M3EColorScheme scheme, String? colorName) {
    final base = parseColor(colorName);
    if (base == null) return scheme.primary;
    return scheme.brightness == .dark ? Color.lerp(base, scheme.onSurface, 0.4)! : base;
  }
}
