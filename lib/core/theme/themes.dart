import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class Themes {
  static const seedColor = Color(0xFF00306B);

  static final M3EThemeData m3e = M3EThemeData.light(seedColor: seedColor);

  static ThemeData get light => m3e.toThemeData();
  static ThemeData get dark => m3e.deriveDarkTemplate().toThemeData();
}
