# FicFetch

A Dart library for scraping fanfiction metadata from **AO3** (Archive of Our Own),
**FanFiction.net**, and **SIYE** (Sink Into Your Eyes).

Designed for use in Flutter — native clients use `IOClient`, web clients inject a
custom proxy-based `http.Client` to overcome CORS limitations.

## Install

```yaml
# pubspec.yaml
dependencies:
  ficfetch:
    git:
      url: https://github.com/your-org/ficfetch.git
```

Or from a local path:

```yaml
dependencies:
  ficfetch:
    path: ../ficfetch
```

## Usage

```dart
import 'package:http/http.dart' show IOClient;
import 'package:ficfetch/ficfetch.dart';

void main() async {
  final client = FicfetchClient(IOClient());

  final meta = await client.fetchMetadata(
    'https://archiveofourown.org/works/16957743',
  );
  print(meta.title);  // "for as long as you need us"
  print(meta.author); // "ballerinaroy"

  // For restricted AO3 works, pass a session token:
  final restricted = await client.fetchMetadata(
    'https://archiveofourown.org/works/12345',
    ao3SessionToken: 'your_otwarchive_session_value',
  );
}
```

### Web usage (behind CORS)

On web, same-origin policy prevents direct fetches to fanfiction sites.
Create a proxy-backed client instead:

```dart
import 'package:ficfetch/ficfetch.dart';

// Your custom client that routes through a proxy server
final proxyClient = MyProxyClient('https://my-proxy.example.com');
final client = FicfetchClient(proxyClient);

final meta = await client.fetchMetadata(
  'https://archiveofourown.org/works/16957743',
);
```

Any `http.Client` implementation works — the library only calls `get(Uri)` and
reads the response body.

## Supported sites

| Site | URL pattern | Canonical form |
|------|-------------|----------------|
| AO3 | `archiveofourown.org/works/<id>` (also `.com`, `.net`, `.gay`, `ao3.org`) | `https://archiveofourown.org/works/<id>` |
| FanFiction.net | `fanfiction.net/s/<id>/…` (also `m.` and `www.`) | `https://www.fanfiction.net/s/<id>/1/<slug>` |
| SIYE | `siye.co.uk/viewstory.php?sid=<id>` | `https://siye.co.uk/viewstory.php?sid=<id>` |

## Response model

```dart
class FicMetadata {
  String title;
  String author;
  String url;
  int? wordCount;
  int? chapterCount;
  List<String> tags;
  String? createdDate;   // ISO 8601 "yyyy-MM-dd"
  String? updatedDate;
  Site site;              // ao3 | fanfictionNet | siye
  String status;          // "Completed" | "Ongoing"
  String? description;

  Map<String, dynamic> toJson();  // JSON-serializable
}
```

## Exceptions

| Exception | Meaning |
|-----------|---------|
| `UnsupportedUrlError` | URL host not recognized or missing required identifiers |
| `AuthRequiredError` | AO3 work requires authentication (restricted or invalid session) |
| `StoryNotFoundError` | Story not found on the target site |
| `ParseError` | Page fetched but metadata could not be parsed |
| `FetchError` | Upstream fetch failed (timeout, block, transport error) |

## Testing

```bash
dart pub get
dart test
```

Fixture HTML files in `test/fixtures/` enable parser tests without network access.

