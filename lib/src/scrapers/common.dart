import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart';

/// Strips non-digit characters and parses an integer.
int? parseInt(String? text) {
  if (text == null || text.isEmpty) return null;
  final cleaned = text.replaceAll(RegExp(r'[^\d]'), '');
  return cleaned.isEmpty ? null : int.parse(cleaned);
}

/// Converts a date string to ISO 8601 format (`yyyy-MM-dd`).
///
/// Supports input formats: `yyyy-MM-dd`, `yyyy.MM.dd`, `MM/dd/yyyy`,
/// `d MMM yyyy` (e.g. "12 Nov 2018").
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

  // d MMM yyyy (e.g. "12 Nov 2018")
  final monMatch = RegExp(
    r'^(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{4})$',
  ).firstMatch(s);
  if (monMatch != null) {
    const months = {
      'Jan': '01',
      'Feb': '02',
      'Mar': '03',
      'Apr': '04',
      'May': '05',
      'Jun': '06',
      'Jul': '07',
      'Aug': '08',
      'Sep': '09',
      'Oct': '10',
      'Nov': '11',
      'Dec': '12',
    };
    final m = months[monMatch.group(2)];
    if (m != null) {
      return '${monMatch.group(3)}-$m-${monMatch.group(1)!.padLeft(2, '0')}';
    }
  }

  return null;
}

/// Decodes response body bytes, replacing invalid UTF-8 sequences with U+FFFD.
///
/// Some sites (e.g. SIYE) declare `charset=utf-8` but serve mixed-encoding
/// content with isolated invalid byte sequences. `allowMalformed: true`
/// keeps valid UTF-8 intact while replacing only the bad bytes, avoiding
/// both crashes and garbled text from falling back to latin1.
String decodeBody(Response response) {
  return utf8.decode(response.bodyBytes, allowMalformed: true);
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

/// Detects Cloudflare interstitial / challenge pages.
///
/// Cloudflare returns 403 (or occasionally 503) with a body containing
/// signature text like "Just a moment..." or challenge scripts.
/// This check avoids treating a genuine 403 (e.g. AO3 login wall)
/// as a Cloudflare block.
bool isCloudflareBlock(Response response) {
  if (response.statusCode != 403 && response.statusCode != 503) return false;
  final body = decodeBody(response);
  return body.contains('Just a moment...') ||
      body.contains('cf-browser-verify') ||
      body.contains('Checking your browser') ||
      body.contains('_cf_chl_opt') ||
      body.contains('challenge-platform') ||
      body.contains('/cdn-cgi/l/challenge-platform');
}

/// Retries a fetch with exponential backoff + jitter on Cloudflare blocks.
///
/// If the response is a Cloudflare interstitial (403/503 with challenge
/// text), waits with backoff then retries. Non-Cloudflare responses
/// (including genuine 403s) are returned immediately without retry.
///
/// [maxRetries] defaults to 3 (4 total attempts).
/// [baseDelay] defaults to 1 second. Delays: ~1s, ~2s, ~4s + jitter.
Future<Response> retryWithBackoff(
  Future<Response> Function() fetchFn, {
  int maxRetries = 3,
  Duration baseDelay = const Duration(seconds: 1),
}) async {
  final rng = Random();
  Response? lastResponse;
  for (var attempt = 0; attempt <= maxRetries; attempt++) {
    lastResponse = await fetchFn();
    if (!isCloudflareBlock(lastResponse)) return lastResponse;
    if (attempt < maxRetries) {
      final delay = baseDelay * (1 << attempt);
      final jitter = Duration(milliseconds: rng.nextInt(1000));
      await Future.delayed(delay + jitter);
    }
  }
  return lastResponse!;
}
