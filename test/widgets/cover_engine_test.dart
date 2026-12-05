import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cover seeding is identical on native and web', () {
    expect(CoverRandom.hashString('Harry Potter::J.K.'), 1745005756);
    expect(CoverRandom.hashString('Sample Fic 42::Author 8'), 3757371350);

    final rand = CoverRandom(CoverRandom.hashString('Harry Potter::J.K.'));
    expect(
      [for (var i = 0; i < 3; i++) rand.nextDouble()],
      [0.5367327178828418, 0.5158782361540943, 0.9834134795237333],
    );
  });
}
