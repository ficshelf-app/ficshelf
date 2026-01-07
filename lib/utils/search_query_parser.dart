import 'package:ficshelf/models/search_criteria.dart';

class _RatingRange {
  final int? min;
  final int? max;
  _RatingRange({this.min, this.max});
}

class _DateRange {
  final DateTime? from;
  final DateTime? to;
  _DateRange({this.from, this.to});
}

class SearchQueryParser {
  static SearchCriteria parse(String query) {
    final titleQueries = <String>[];
    final authorQueries = <String>[];
    final descriptionQueries = <String>[];
    final reviewQueries = <String>[];
    final tagQueries = <String>[];
    final untaggedQueries = <String>[];

    String? readStatus;
    int? ratingMin;
    int? ratingMax;
    DateTime? addedAtFrom;
    DateTime? addedAtTo;

    int i = 0;
    while (i < query.length) {
      i = _skipWhitespace(query, i);

      if (i >= query.length) break;

      if (_isTagStart(query, i)) {
        final result = _parseTag(query, i);
        if (result != null) {
          final (tagName, tagValue, nextIndex) = result;
          switch (tagName) {
            case 'title':
              titleQueries.add(tagValue);
            case 'author':
              authorQueries.add(tagValue);
            case 'description':
              descriptionQueries.add(tagValue);
            case 'review':
              reviewQueries.add(tagValue);
            case 'tag':
              tagQueries.add(tagValue);
            case 'read_status':
              readStatus = tagValue;
            case 'rating':
              final rating = _parseRating(tagValue);
              if (rating != null) {
                ratingMin = rating.min;
                ratingMax = rating.max;
              }
            case 'added_at':
              final dates = _parseDateRange(tagValue);
              if (dates != null) {
                addedAtFrom = dates.from;
                addedAtTo = dates.to;
              }
          }
          i = nextIndex;
        } else {
          i++;
        }
      } else {
        final word = _extractWord(query, i);
        if (word.isNotEmpty) {
          untaggedQueries.add(word);
          i += word.length;
        } else {
          i++;
        }
      }
    }

    return SearchCriteria(
      titleQueries: titleQueries,
      authorQueries: authorQueries,
      descriptionQueries: descriptionQueries,
      reviewQueries: reviewQueries,
      tagQueries: tagQueries,
      untaggedQueries: untaggedQueries,
      readStatus: readStatus,
      ratingMin: ratingMin,
      ratingMax: ratingMax,
      addedAtFrom: addedAtFrom,
      addedAtTo: addedAtTo,
    );
  }

  static int _skipWhitespace(String query, int index) {
    while (index < query.length && query[index].trim().isEmpty) {
      index++;
    }
    return index;
  }

  static bool _isTagStart(String query, int index) {
    if (index >= query.length) return false;

    int i = index;
    while (i < query.length && _isIdentifierChar(query[i])) {
      i++;
    }

    if (i == index) return false;
    if (i >= query.length) return false;

    return query[i] == ':';
  }

  static bool _isIdentifierChar(String char) {
    return RegExp(r'^[a-z_]').hasMatch(char);
  }

  static (String, String, int)? _parseTag(String query, int index) {
    final colonIndex = query.indexOf(':', index);
    if (colonIndex == -1 || colonIndex == index) return null;

    final tagName = query.substring(index, colonIndex).toLowerCase();
    int valueStart = colonIndex + 1;

    if (valueStart >= query.length) {
      return (tagName, '', valueStart);
    }

    if (query[valueStart] == '"') {
      return _parseQuotedValue(query, tagName, valueStart);
    } else {
      return _parseUnquotedValue(query, tagName, valueStart);
    }
  }

  static (String, String, int)? _parseQuotedValue(String query, String tagName, int startIndex) {
    final openQuoteIndex = startIndex;
    final closeQuoteIndex = query.indexOf('"', openQuoteIndex + 1);

    if (closeQuoteIndex == -1) {
      final value = query.substring(openQuoteIndex + 1);
      return (tagName, value, query.length);
    }

    final value = query.substring(openQuoteIndex + 1, closeQuoteIndex);
    return (tagName, value, closeQuoteIndex + 1);
  }

  static (String, String, int)? _parseUnquotedValue(String query, String tagName, int startIndex) {
    final spaceIndex = query.indexOf(' ', startIndex);

    if (spaceIndex == -1) {
      final value = query.substring(startIndex);
      return (tagName, value, query.length);
    }

    final value = query.substring(startIndex, spaceIndex);
    return (tagName, value, spaceIndex);
  }

  static String _extractWord(String query, int index) {
    int endIndex = index;
    while (endIndex < query.length && query[endIndex].trim().isNotEmpty) {
      endIndex++;
    }
    return query.substring(index, endIndex);
  }

  static _RatingRange? _parseRating(String value) {
    if (value.contains('..')) {
      final parts = value.split('..');
      if (parts.length == 2) {
        final min = int.tryParse(parts[0]);
        final max = int.tryParse(parts[1]);
        if (min != null && max != null) {
          return _RatingRange(min: min, max: max);
        }
      }
    } else if (value.endsWith('+')) {
      final min = int.tryParse(value.substring(0, value.length - 1));
      if (min != null) {
        return _RatingRange(min: min, max: null);
      }
    } else if (value.startsWith('<=')) {
      final max = int.tryParse(value.substring(2));
      if (max != null) {
        return _RatingRange(min: null, max: max);
      }
    } else if (value.startsWith('<')) {
      final max = int.tryParse(value.substring(1));
      if (max != null) {
        return _RatingRange(min: null, max: max - 1);
      }
    } else if (value.startsWith('>=')) {
      final min = int.tryParse(value.substring(2));
      if (min != null) {
        return _RatingRange(min: min, max: null);
      }
    } else if (value.startsWith('>')) {
      final min = int.tryParse(value.substring(1));
      if (min != null) {
        return _RatingRange(min: min + 1, max: null);
      }
    } else {
      final rating = int.tryParse(value);
      if (rating != null) {
        return _RatingRange(min: rating, max: rating);
      }
    }
    return null;
  }

  static _DateRange? _parseDateRange(String value) {
    if (value.contains('..')) {
      final parts = value.split('..');
      if (parts.length == 2) {
        final from = DateTime.tryParse(parts[0]);
        final to = DateTime.tryParse(parts[1]);
        if (from != null && to != null) {
          return _DateRange(from: from, to: to);
        }
      }
    } else if (value.startsWith('>=')) {
      final from = DateTime.tryParse(value.substring(2));
      if (from != null) {
        return _DateRange(from: from, to: null);
      }
    } else if (value.startsWith('<=')) {
      final to = DateTime.tryParse(value.substring(2));
      if (to != null) {
        return _DateRange(from: null, to: to);
      }
    } else if (value.startsWith('>')) {
      final from = DateTime.tryParse(value.substring(1));
      if (from != null) {
        return _DateRange(from: from.add(const Duration(days: 1)), to: null);
      }
    } else if (value.startsWith('<')) {
      final to = DateTime.tryParse(value.substring(1));
      if (to != null) {
        return _DateRange(from: null, to: to.subtract(const Duration(seconds: 1)));
      }
    } else {
      final date = DateTime.tryParse(value);
      if (date != null) {
        final from = date;
        final to = date.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
        return _DateRange(from: from, to: to);
      }
    }
    return null;
  }
}
