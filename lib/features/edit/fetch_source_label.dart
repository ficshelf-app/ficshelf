import 'package:ficfetch/ficfetch.dart';

String fetchSourceLabel(FicSource source, Site site) => switch (source) {
  FicSource.fichub => 'fichub',
  FicSource.ffnApp => 'ffn (api)',
  FicSource.direct || FicSource.proxy => '${site.name} (${source.name})',
};

String fetchedFromLabel(FicSource source) => switch (source) {
  FicSource.ffnApp => 'the FanFiction.net app',
  FicSource.direct || FicSource.proxy => 'the original site',
  FicSource.fichub => 'FicHub',
};
