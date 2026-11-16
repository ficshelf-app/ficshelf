import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

UnseenUpdateFic _unseen(String title, RefreshUpdate update, {String id = 'id'}) =>
    (fic: createTestFic(id: id, title: title, author: 'Author'), update: update);

void main() {
  group('summarizeUpdates', () {
    test('a single fic opens its details and names what changed', () {
      final summary = summarizeUpdates([_unseen('Alpha', .newChapters, id: 'a')]);

      expect(summary.title, '1 fic updated');
      expect(summary.lines, ['Alpha · Author: new chapters']);
      expect(summary.more, isNull);
      expect(summary.payload, 'a');
    });

    test('several fics open the library', () {
      final summary = summarizeUpdates([
        _unseen('Alpha', .newChapters, id: 'a'),
        _unseen('Beta', .completed, id: 'b'),
      ]);

      expect(summary.title, '2 fics updated');
      expect(summary.lines, ['Alpha · Author: new chapters', 'Beta · Author: completed']);
      expect(summary.payload, isNull);
    });

    test('lines past the limit collapse into a "+N more" summary', () {
      final summary = summarizeUpdates([
        for (var i = 0; i < 9; i++) _unseen('Fic $i', .newChapters, id: '$i'),
      ]);

      expect(summary.title, '9 fics updated');
      expect(summary.lines, hasLength(6));
      expect(summary.more, '+3 more');
    });
  });
}
