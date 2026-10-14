import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

const _allowedTags = {
  'p', 'div', 'span', 'br', 'hr', 'blockquote', 'pre', 'code', //
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'b', 'strong', 'i', 'em', 'u', 's', 'del', 'ins', 'sub', 'sup', 'small',
  'ul', 'ol', 'li', 'dl', 'dt', 'dd',
  'table', 'thead', 'tbody', 'tr', 'td', 'th',
  'a',
};

const _voidTags = {'br', 'hr'};

const _droppedWithContent = {'script', 'style', 'iframe', 'object', 'embed'};

final _invalidXmlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F￾￿]');

final _safeHref = RegExp(r'^(https?:|mailto:|#)', caseSensitive: false);

String escapeXml(String text) => text
    .replaceAll(_invalidXmlChars, '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Converts a fragment of site HTML into well-formed XHTML.
///
/// Doubles as the sanitiser: only [_allowedTags] survive (other elements are
/// unwrapped), scripts and styles are dropped with their content, and the only
/// attribute kept is a safe `href` on links.
String toXhtml(String html) {
  final out = StringBuffer();
  for (final node in html_parser.parseFragment(html).nodes) {
    _write(node, out);
  }
  return out.toString();
}

void _write(Node node, StringBuffer out) {
  switch (node) {
    case Text(:final text):
      out.write(escapeXml(text));
    case Element(:final localName?)
        when _droppedWithContent.contains(localName):
      break;
    case Element(:final localName?, :final nodes):
      if (!_allowedTags.contains(localName)) {
        for (final child in nodes) {
          _write(child, out);
        }
      } else if (_voidTags.contains(localName)) {
        out.write('<$localName/>');
      } else {
        out.write('<$localName${_href(node)}>');
        for (final child in nodes) {
          _write(child, out);
        }
        out.write('</$localName>');
      }
    default:
      break;
  }
}

String _href(Element element) {
  final href = element.attributes['href']?.trim();
  if (element.localName != 'a' || href == null || !_safeHref.hasMatch(href)) {
    return '';
  }
  return ' href="${escapeXml(href)}"';
}
