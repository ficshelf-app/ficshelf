import 'package:material_ui/material_ui.dart';

class ShelfColors {
  static const Map<String, Color> shelfColors = {
    'red': Colors.red,
    'blue': Colors.blue,
    'green': Colors.green,
    'yellow': Colors.yellow,
    'orange': Colors.orange,
    'purple': Colors.purple,
    'pink': Colors.pink,
    'grey': Colors.grey,
    'pine': Color(0xFF285C56),
  };

  static Color? parseColor(String? colorName) {
    if (colorName == null) return null;
    final name = colorName.toLowerCase();
    if (name == 'gray') return Colors.grey;
    return shelfColors[name];
  }
}
