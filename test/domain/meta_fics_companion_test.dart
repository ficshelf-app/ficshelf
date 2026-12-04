import 'package:ficshelf/core/domain/meta_fics_companion.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps fetched metadata to the fields the edit form fills', () {
    final created = DateTime.utc(2020);
    final updated = DateTime.utc(2021);
    final fic = Meta(
      author: 'Author',
      source: 'https://archiveofourown.org/works/1',
      tags: ['Fluff', 'Angst'],
      title: 'Title',
      words: 1200,
      chapters: 3,
      created: created,
      updated: updated,
      description: '<p>A &amp; B</p>',
      status: 'ongoing',
    ).toFicsCompanion();

    expect(fic.title.value, 'Title');
    expect(fic.author.value, 'Author');
    expect(fic.words.value, 1200);
    expect(fic.source.value, 'https://archiveofourown.org/works/1');
    expect(fic.description.value, 'A & B');
    expect(fic.chapters.value, 3);
    expect(fic.status.value, FicStatus.ongoing);
    expect(fic.createdAt.value, created);
    expect(fic.updatedAt.value, updated);
    expect(fic.tags.value, '["Fluff","Angst"]');
    expect(fic.readStatus.present, isFalse);
  });

  test('plainTextDescription keeps real text and converts legacy HTML', () {
    expect(plainTextDescription('A & B; C'), 'A & B; C');
    expect(plainTextDescription('&amp;'), '&');
    expect(plainTextDescription('<p>x</p>'), 'x');
    expect(plainTextDescription('One\n\nTwo'), 'One\n\nTwo');
    expect(plainTextDescription(null), '');
  });

  test('falls back to form defaults for missing metadata', () {
    final fic = Meta(
      author: 'A',
      source: '',
      tags: const [],
      title: 'T',
      words: 0,
    ).toFicsCompanion();

    expect(fic.source.value, isNull);
    expect(fic.description.value, isNull);
    expect(fic.chapters.value, 1);
    expect(fic.status.value, FicStatus.complete);
    expect(fic.tags.value, '[]');
  });
}
