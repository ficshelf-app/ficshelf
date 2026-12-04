import 'dart:convert';
import 'dart:io';

import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';
import 'package:ficfetch/ficfetch.dart';

/// Exit codes, so scripts can branch on the failure kind.
const _ok = 0;
const _fetchFailed = 1;
const _badUsage = 2;
const _notFound = 3;
const _authRequired = 4;
const _parseFailed = 5;

const _usage = '''
ficfetch — fetch fanfiction metadata as JSON

Usage:
  ficfetch <url> [options]

Options:
  -t, --token <token>   AO3 session token, for restricted works
  -e, --epub            Download EPUB rather than metadata JSON
  -o, --output <path>   Write EPUB output to specified path
      --compact         Print the JSON on a single line
  -p, --pretty          Print indented JSON (default)
  -h, --help            Show this help

Examples:
  ficfetch https://archiveofourown.org/works/16957743
  ficfetch https://archiveofourown.org/works/16957743 --epub
  ficfetch https://www.fanfiction.net/s/5782108/1/ -o story.epub
  ficfetch https://www.fanfiction.net/s/5782108/1/ --compact
  ficfetch --token "\$AO3_TOKEN" https://archiveofourown.org/works/12345

Exit codes: 0 ok, 1 fetch failed, 2 bad usage, 3 not found,
            4 auth required, 5 parse failed.
''';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr
      ..writeln('ficfetch: missing <url>')
      ..write(_usage);
    exit(_badUsage);
  }

  String? url;
  String? token;
  String? outputPath;
  var downloadEpub = false;
  var pretty = true;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '-h' || '--help':
        stdout.write(_usage);
        return;
      case '-p' || '--pretty':
        pretty = true;
      case '--compact':
        pretty = false;
      case '-e' || '--epub':
        downloadEpub = true;
      case '-o' || '--output':
        if (++i >= args.length) {
          stderr.writeln('ficfetch: $arg requires a value');
          exit(_badUsage);
        }
        outputPath = args[i];
      case '-t' || '--token':
        if (++i >= args.length) {
          stderr.writeln('ficfetch: $arg requires a value');
          exit(_badUsage);
        }
        token = args[i];
      default:
        // Support both `--token=x` and `--token x`.
        if (arg.startsWith('--token=')) {
          token = arg.substring('--token='.length);
        } else if (arg.startsWith('--output=')) {
          outputPath = arg.substring('--output='.length);
        } else if (arg.startsWith('-')) {
          stderr.writeln('ficfetch: unknown option "$arg"');
          exit(_badUsage);
        } else if (url == null) {
          url = arg;
        } else {
          stderr.writeln('ficfetch: unexpected argument "$arg"');
          exit(_badUsage);
        }
    }
  }

  if (url == null) {
    stderr
      ..writeln('ficfetch: missing <url>')
      ..write(_usage);
    exit(_badUsage);
  }

  final curl = CurlImpersonateClient(
    defaultImpersonate: BrowserProfile.chromeAndroid,
  );
  // On desktop (anything that is not iOS/Android) curl_impersonate_dart
  // cannot load its native library and silently degrades to a plain
  // package:http client — requests still succeed, but with a dart:io
  // User-Agent and TLS fingerprint rather than an impersonated browser's.
  // That is not an error, but it is not what this binary appears to do, so
  // say so rather than leaving it to be discovered during a block.
  if (!curl.isNative) {
    stderr.writeln(
      'ficfetch: warning: TLS impersonation is inactive on '
      '${Platform.operatingSystem} (native libcurl-impersonate unavailable). '
      'Requests use a plain dart:io fingerprint, which anti-bot providers may '
      'block. Run on iOS/Android for real impersonation.',
    );
  }
  final client = FicfetchClient(curl);

  try {
    if (downloadEpub || outputPath != null) {
      final epub = await client.downloadEpub(url, ao3SessionToken: token);
      final destination = outputPath ?? epub.fileName;
      await File(destination).writeAsBytes(epub.bytes);
      stdout.writeln(
        'Downloaded "${epub.fileName}" to $destination (${epub.bytes.length} bytes)',
      );
      exit(_ok);
    }

    final meta = await client.fetchMetadata(url, ao3SessionToken: token);
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    stdout.writeln(encoder.convert(meta.toJson()));
    exit(_ok);
  } on UnsupportedUrlException catch (e) {
    _fail(_badUsage, 'unsupported_url', e.message);
  } on StoryNotFoundException catch (e) {
    _fail(_notFound, 'not_found', e.message);
  } on AuthRequiredException catch (e) {
    _fail(_authRequired, 'auth_required', e.message);
  } on ParseException catch (e) {
    _fail(_parseFailed, 'parse_error', e.message);
  } on FetchException catch (e) {
    _fail(_fetchFailed, 'fetch_error', e.message);
  } on Exception catch (e) {
    _fail(_fetchFailed, 'error', '$e');
  } finally {
    client.close();
  }
}

/// Reports a failure as JSON on stderr, so `2>err.json` stays machine-readable.
Never _fail(int code, String type, String message) {
  stderr.writeln(jsonEncode({'error': type, 'message': message}));
  exit(code);
}
