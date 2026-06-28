/// Strips non-digit characters and parses an integer.
int? parseInt(String? text) {
  if (text == null || text.isEmpty) return null;
  final cleaned = text.replaceAll(RegExp(r'[^\d]'), '');
  return cleaned.isEmpty ? null : int.parse(cleaned);
}

/// Converts a date string to ISO 8601 format (`yyyy-MM-dd`).
///
/// Supports input formats: `yyyy-MM-dd`, `yyyy.MM.dd`, `MM/dd/yyyy`.
String? isoDate(String? dateStr) {
  if (dateStr == null || dateStr.isEmpty) return null;
  final s = dateStr.trim();

  // Already ISO: yyyy-MM-dd
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return s;

  // yyyy.MM.dd
  final dotMatch = RegExp(r'^(\d{4})\.(\d{2})\.(\d{2})$').firstMatch(s);
  if (dotMatch != null) {
    return '${dotMatch.group(1)}-${dotMatch.group(2)}-${dotMatch.group(3)}';
  }

  // MM/dd/yyyy
  final slashMatch = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(s);
  if (slashMatch != null) {
    return '${slashMatch.group(3)}-${slashMatch.group(1)}-${slashMatch.group(2)}';
  }

  return null;
}

/// Converts a Unix epoch timestamp string to a UTC ISO date string.
String? isoFromTimestamp(String? ts) {
  if (ts == null || ts.isEmpty) return null;
  final epoch = int.tryParse(ts);
  if (epoch == null) return null;
  final dt = DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true);
  return '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}
