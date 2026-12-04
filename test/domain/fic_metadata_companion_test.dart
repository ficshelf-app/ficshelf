import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/domain/fic_metadata_companion.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps fetched metadata to the fields the edit form fills', () {
    final fic = const FicMetadata(
      author: 'Author',
      source: 'https://archiveofourown.org/works/1',
      tags: ['Fluff', 'Angst'],
      title: 'Title',
      wordCount: 1200,
      chapterCount: 3,
      createdDate: '2020-01-01T00:00:00Z',
      updatedDate: '2021-01-01T00:00:00Z',
      description: '<p>A &amp; B</p>',
      site: .ao3,
      status: 'Ongoing',
    ).toFicsCompanion();

    expect(fic.title.value, 'Title');
    expect(fic.author.value, 'Author');
    expect(fic.words.value, 1200);
    expect(fic.source.value, 'https://archiveofourown.org/works/1');
    expect(fic.description.value, 'A & B');
    expect(fic.chapters.value, 3);
    expect(fic.status.value, FicStatus.ongoing);
    expect(fic.createdAt.value, DateTime.utc(2020));
    expect(fic.updatedAt.value, DateTime.utc(2021));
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
    const metadata = FicMetadata(
      author: 'A',
      source: '',
      tags: [],
      title: 'T',
      site: .ao3,
      status: 'hiatus',
    );
    final fic = metadata.toFicsCompanion();

    expect(metadata.ficStatus, isNull);
    expect(fic.words.value, 0);
    expect(fic.source.value, isNull);
    expect(fic.description.value, isNull);
    expect(fic.chapters.value, 1);
    expect(fic.status.value, FicStatus.complete);
    expect(fic.tags.value, '[]');
  });
}
