import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/features/edit/fetch_source_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names the site and the route for first-party fetches', () {
    expect(fetchSourceLabel(FicSource.direct, Site.ffn), 'ffn (direct)');
    expect(fetchSourceLabel(FicSource.proxy, Site.ffn), 'ffn (proxy)');
    expect(fetchSourceLabel(FicSource.direct, Site.ao3), 'ao3 (direct)');
    expect(fetchSourceLabel(FicSource.proxy, Site.siye), 'siye (proxy)');
  });

  test('names the FFN app as api and FicHub on its own', () {
    expect(fetchSourceLabel(FicSource.ffnApp, Site.ffn), 'ffn (api)');
    expect(fetchSourceLabel(FicSource.fichub, Site.ao3), 'fichub');
  });
}
