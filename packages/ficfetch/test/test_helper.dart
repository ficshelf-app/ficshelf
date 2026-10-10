import 'dart:io';

File fixtureFile(String path) {
  final direct = File(path);
  if (direct.existsSync()) return direct;
  return File('packages/ficfetch/$path');
}

String fixture(String name) =>
    fixtureFile('test/fixtures/$name').readAsStringSync();
