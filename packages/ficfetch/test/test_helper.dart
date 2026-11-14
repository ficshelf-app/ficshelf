import 'dart:io';

File fixtureFile(String path) {
  final direct = File(path);
  if (direct.existsSync()) return direct;
  return File('packages/ficfetch/$path');
}

String fixture(String name) =>
    fixtureFile('test/fixtures/$name').readAsStringSync();

/// The FFN story fixture with its chapter picker cut or padded to [count].
String ffnStoryWithChapters(
  int count,
) => fixture('ffn_5782108.html').replaceAllMapped(
  RegExp(
    r'(<SELECT[^>]*Name=chapter[^>]*>).*?(</SELECT>)',
    caseSensitive: false,
    dotAll: true,
  ),
  (m) =>
      '${m[1]}'
      '${[for (var i = 1; i <= count; i++) '<option value=$i>$i</option>'].join()}'
      '${m[2]}',
);
