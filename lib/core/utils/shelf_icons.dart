import 'package:material_ui/material_ui.dart';

class ShelfIcons {
  static const Map<String, IconData> icons = {
    'shelves': Icons.shelves,
    'book': Icons.book,
    'menu_book': Icons.menu_book,
    'library_books': Icons.library_books,
    'bookmarks': Icons.bookmarks,
    'favorite': Icons.favorite,
    'star': Icons.star,
    'whatshot': Icons.whatshot,
    'schedule': Icons.schedule,
    'history': Icons.history,
    'check_circle': Icons.check_circle,
    'cancel': Icons.cancel,
    'error': Icons.error,
    'category': Icons.category,
    'label': Icons.label,
    'tag': Icons.tag,
    'folder': Icons.folder,
    'person': Icons.person,
    'group': Icons.group,
    'public': Icons.public,
    'home': Icons.home,
    'work': Icons.work,
    'school': Icons.school,
    'local_cafe': Icons.local_cafe,
    'nightlight': Icons.nightlight,
    'wb_sunny': Icons.wb_sunny,
    'looks': Icons.looks,
    'filter_drama': Icons.filter_drama,
    'pets': Icons.pets,
    'eco': Icons.eco,
    'flight': Icons.flight,
    'build': Icons.build,
    'emoji_events': Icons.emoji_events,
    'local_fire_department': Icons.local_fire_department,
    'auto_awesome': Icons.auto_awesome,
    'bolt': Icons.bolt,
    'spa': Icons.spa,
    'palette': Icons.palette,
    'brush': Icons.brush,
    'music_note': Icons.music_note,
    'movie': Icons.movie,
    'format_quote': Icons.format_quote,
  };

  static const String defaultIconName = 'shelves';

  static IconData getIcon(String? name) {
    if (name == null || !icons.containsKey(name)) {
      return icons[defaultIconName]!;
    }
    return icons[name]!;
  }

  static String getName(IconData icon) {
    return icons.entries
        .firstWhere((element) => element.value == icon, orElse: () => icons.entries.first)
        .key;
  }
}
