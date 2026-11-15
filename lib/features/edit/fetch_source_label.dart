import 'package:ficfetch/ficfetch.dart';

String fetchSourceLabel(FicSource source, Site site) => switch (source) {
  FicSource.fichub => 'fichub',
  FicSource.ffnApp => 'ffn (api)',
  FicSource.direct || FicSource.proxy => '${site.name} (${source.name})',
};
