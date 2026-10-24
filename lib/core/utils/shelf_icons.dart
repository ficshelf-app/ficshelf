import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfIcons {
  static const Map<String, IconData> icons = {
    'shelves': M3EIcons.shelves,
    'book': M3EIcons.book,
    'menu_book': M3EIcons.menu_book,
    'library_books': M3EIcons.library_books,
    'bookmarks': M3EIcons.bookmarks,
    'favorite': M3EIcons.favorite,
    'star': M3EIcons.star,
    'whatshot': M3EIcons.whatshot,
    'schedule': M3EIcons.schedule,
    'history': M3EIcons.history,
    'check_circle': M3EIcons.check_circle,
    'cancel': M3EIcons.cancel,
    'error': M3EIcons.error,
    'category': M3EIcons.category,
    'label': M3EIcons.label,
    'tag': M3EIcons.tag,
    'folder': M3EIcons.folder,
    'person': M3EIcons.person,
    'group': M3EIcons.group,
    'public': M3EIcons.public,
    'home': M3EIcons.home,
    'work': M3EIcons.work,
    'school': M3EIcons.school,
    'local_cafe': M3EIcons.local_cafe,
    'nightlight': M3EIcons.nightlight,
    'wb_sunny': M3EIcons.wb_sunny,
    'looks': M3EIcons.looks,
    'filter_drama': M3EIcons.filter_drama,
    'pets': M3EIcons.pets,
    'eco': M3EIcons.eco,
    'flight': M3EIcons.flight,
    'build': M3EIcons.build,
    'emoji_events': M3EIcons.emoji_events,
    'local_fire_department': M3EIcons.local_fire_department,
    'auto_awesome': M3EIcons.auto_awesome,
    'bolt': M3EIcons.bolt,
    'spa': M3EIcons.spa,
    'palette': M3EIcons.palette,
    'brush': M3EIcons.brush,
    'music_note': M3EIcons.music_note,
    'movie': M3EIcons.movie,
    'format_quote': M3EIcons.format_quote,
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
