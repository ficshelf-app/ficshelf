import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';
import 'internal.dart';

String _extractSid(String canonicalUrl) {
  final m = RegExp(r'sid=(\d+)').firstMatch(canonicalUrl);
  if (m == null) {
    throw StoryNotFoundError('SIYE canonical URL missing sid');
  }
  return m.group(1)!;
}

/// Extracts label/value pairs from a SIYE metadata table.
///
/// SIYE metadata is structured as `<b>Key:</b> value<br>` sequences.
Map<String, String> _storyLabels(Element metatable) {
  final labels = <String, String>{};
  for (final b in metatable.querySelectorAll('b')) {
    final text = b.text.trim();
    if (!text.endsWith(':')) continue;
    final key = text.substring(0, text.length - 1);

    // Collect text after this <b> until the next <b> or <br>
    final buffer = StringBuffer();
    final parent = b.parent;
    if (parent != null) {
      var collecting = false;
      for (final node in parent.nodes) {
        if (node == b) {
          collecting = true;
          continue;
        }
        if (!collecting) continue;
        if (node is Element &&
            (node.localName == 'br' || node.localName == 'b')) {
          break;
        }
        if (node is Text) {
          buffer.write(node.text);
        } else if (node is Element && node.localName == 'a') {
          buffer.write(node.text.trim());
        }
      }
    }
    labels[key] = buffer.toString().trim();
  }
  return labels;
}

/// The summary runs from its `<b>Summary:</b>` label to the next label, and
/// may span several `<br>`-separated paragraphs.
String? _storySummary(Element metatable) {
  for (final label in metatable.querySelectorAll('b')) {
    if (label.text.trim() != 'Summary:') continue;
    final summary = DocumentFragment();
    for (final node
        in label.parent!.nodes.skipWhile((n) => n != label).skip(1)) {
      if (node is Element && node.localName == 'b') break;
      summary.append(node.clone(true));
    }
    return htmlToText(summary);
  }
  return null;
}

/// Parses SIYE story + author HTML into [FicMetadata].
///
/// This is a pure synchronous function that works on raw HTML strings.
FicMetadata parseSiye(
  String storyHtml,
  String authorHtml,
  String canonicalUrl,
) {
  final storyDoc = html_parser.parse(storyHtml);
  final metatable = storyDoc.querySelector('table[width="95%"]');
  if (metatable == null) {
    throw StoryNotFoundError('SIYE metadata table not found');
  }

  final titleEl = metatable.querySelector('h3');
  var title = '';
  if (titleEl != null) {
    // Get direct text node before any child elements
    for (final child in titleEl.nodes) {
      if (child is Text) {
        title = child.text.trim();
        break;
      }
    }
  }

  final authorEl = metatable.querySelector('a[href^="viewuser.php?uid="]');
  final author = authorEl?.text.trim() ?? '';

  final labels = _storyLabels(metatable);
  final category = labels['Category'] ?? '';
  final characters = labels['Characters'] ?? '';
  final genres = labels['Genres'] ?? '';
  final warnings = labels['Warnings'] ?? '';
  final description = _storySummary(metatable);

  final sid = _extractSid(canonicalUrl);
  final authorDoc = html_parser.parse(authorHtml);
  final titleA = authorDoc.querySelector('a[href="viewstory.php?sid=$sid"]');

  int? wordCount;
  int? chapterCount;
  String? created;
  String? updated;
  String? completed;

  if (titleA != null) {
    final cell = titleA.parent;
    Element? desc;
    if (cell != null) {
      desc = cell.querySelector('div.desc');
      // Check next sibling within the same row
      if (desc == null) {
        final nxt = cell.nextElementSibling;
        if (nxt != null) desc = nxt.querySelector('div.desc');
      }
      // Some stories split the title link and div.desc across two <tr> rows
      if (desc == null) {
        final parentRow = cell.parent;
        if (parentRow != null) {
          final nextRow = parentRow.nextElementSibling;
          if (nextRow != null) desc = nextRow.querySelector('div.desc');
        }
      }
    }

    if (desc != null) {
      final text = desc.text.replaceAll('\n', ' ');
      for (final part in text.split(RegExp(r'\s+-\s+'))) {
        if (!part.contains(':')) continue;
        final colonIdx = part.indexOf(':');
        final key = part.substring(0, colonIdx).trim();
        final value = part.substring(colonIdx + 1).trim();
        switch (key) {
          case 'Words':
            wordCount = parseInt(value);
          case 'Chapters':
            chapterCount = parseInt(value);
          case 'Published':
            created = isoDate(value);
          case 'Updated':
            updated = isoDate(value);
          case 'Completed':
            completed = value;
        }
      }

      if (completed == null) {
        final cm = RegExp(r'Completed:\s*(\w+)').firstMatch(text);
        if (cm != null) completed = cm.group(1);
      }
    }
  }

  chapterCount ??= (() {
    final links = storyDoc.querySelectorAll(
      'a[href*="viewstory.php?sid=$sid&chapter="]',
    );
    return links.isEmpty ? 1 : links.length;
  })();

  final status = completed == 'Yes' ? 'Completed' : 'Ongoing';

  final tags = <String>[];
  if (category.isNotEmpty) tags.add(category);
  if (genres.isNotEmpty) {
    tags.addAll(
      genres.split(',').map((g) => g.trim()).where((g) => g.isNotEmpty),
    );
  }
  if (warnings.isNotEmpty && warnings.toLowerCase() != 'none') {
    tags.addAll(
      warnings.split(',').map((w) => w.trim()).where((w) => w.isNotEmpty),
    );
  }
  final pairings = characters.contains('/') ? [characters] : const <String>[];
  if (characters.isNotEmpty && pairings.isEmpty) tags.add(characters);

  return FicMetadata(
    title: title.isNotEmpty ? title : titleA?.text.trim() ?? '',
    author: author,
    source: canonicalUrl,
    wordCount: wordCount,
    chapterCount: chapterCount,
    tags: tags,
    pairings: pairings,
    createdDate: created,
    updatedDate: updated,
    site: Site.siye,
    status: status,
    description: description.nullIfEmpty,
  );
}

/// Fetches a SIYE story page and its author page via [client], then parses
/// the combined metadata.
Future<FicMetadata> fetchSiye(Client client, String url) async {
  // Fetch story page
  final storyResp = await getOrThrow(client, Uri.parse(url), site: Site.siye);
  final storyHtml = decodeBody(storyResp);

  // Extract author link from story page
  final storyDoc = html_parser.parse(storyHtml);
  final authorA = storyDoc.querySelector('a[href^="viewuser.php?uid="]');
  if (authorA == null) {
    throw StoryNotFoundError('SIYE author link not found');
  }
  final authorUrl = Uri.parse(url).resolve(authorA.attributes['href']!);

  // Fetch author page
  final authorResp = await getOrThrow(client, authorUrl, site: Site.siye);

  return parseSiye(storyHtml, decodeBody(authorResp), url);
}

final _chapterStart = RegExp(
  r'<p class="chaptertitle"><a name="\d+"></a><h4[^>]*>(.*?)</h4></p>',
  dotAll: true,
);
final _chapterPrefix = RegExp(r'^Chapter \d+:\s*');
const _chapterEnd = '<p align="right"><a href="#top">';

/// Splits SIYE's printable full-story view (`chapter=all`) into chapters.
///
/// The print markup is malformed (a `<h4>` inside a `<p>`), so chapters are
/// cut from the raw string rather than the DOM. A page with no chapter markers
/// is returned as a single chapter.
List<Chapter> parseSiyeChapters(String printHtml) {
  final starts = _chapterStart.allMatches(printHtml).toList();
  if (starts.isEmpty) {
    return [Chapter(index: 1, title: 'Chapter 1', html: printHtml)];
  }
  return [
    for (final (i, start) in starts.indexed)
      Chapter(
        index: i + 1,
        title: html_parser
            .parseFragment(start.group(1)!)
            .text!
            .trim()
            .replaceFirst(_chapterPrefix, ''),
        html: _until(
          printHtml.substring(
            start.end,
            i + 1 < starts.length ? starts[i + 1].start : printHtml.length,
          ),
          _chapterEnd,
        ),
      ),
  ];
}

String _until(String text, String marker) {
  final end = text.indexOf(marker);
  return end < 0 ? text : text.substring(0, end);
}

/// Fetches a SIYE story's metadata plus every chapter from its printable view.
Future<FicContent> fetchSiyeContent(Client client, String url) async {
  final metadata = await fetchSiye(client, url);
  final printUrl = Uri.parse(url).replace(
    queryParameters: {
      'action': 'printable',
      'sid': _extractSid(url),
      'textsize': '0',
      'chapter': 'all',
    },
  );
  final response = await getOrThrow(client, printUrl, site: Site.siye);
  return FicContent(
    metadata: metadata,
    chapters: parseSiyeChapters(decodeBody(response)),
  );
}
