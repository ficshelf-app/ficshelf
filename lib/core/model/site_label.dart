import 'package:ficfetch/ficfetch.dart';

extension SiteLabel on Site {
  String get label => switch (this) {
    .ao3 => 'AO3',
    .ffn => 'FanFiction.net',
    .siye => 'SIYE',
    .wattpad => 'Wattpad',
  };
}
