import 'package:flutter/material.dart';

class ShelfUtils {
  static const Map<String, Color> shelfColors = {
    'red': Colors.red,
    'blue': Colors.blue,
    'green': Colors.green,
    'yellow': Colors.yellow,
    'orange': Colors.orange,
    'purple': Colors.purple,
    'pink': Colors.pink,
    'brown': Colors.brown,
    'grey': Colors.grey,
  };

  static Color? parseColor(String? colorName) {
    if (colorName == null) return null;
    final name = colorName.toLowerCase();
    if (name == 'gray') return Colors.grey;
    return shelfColors[name];
  }
}
