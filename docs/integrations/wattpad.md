# Wattpad Integration Spec

FicShelf imports Wattpad stories through ficfetch's `wattpad.dart`, using
Wattpad's private JSON API. Endpoints, payloads and measurements are in
[packages/ficfetch/docs/specs/wattpad.md](../../packages/ficfetch/docs/specs/wattpad.md).

## Policy

Wattpad offers no public API, its Terms of Service say "Don't scrape
Wattpad", and `robots.txt` disallows `/apiv2/*`, which serves chapter text.
FicShelf supports Wattpad anyway, as FanFicFare and WattpadDownloader do, and
limits traffic to what a reader would cause: one request per metadata lookup
and one more per EPUB.

## Architecture

The device and the FicShelf proxy follow the usual source order. They race
when "Fetch from all sources at once" is on; otherwise the device goes first
and the proxy second. FicHub does not support Wattpad, so it is never asked,
and the source picker hides it for Wattpad links.

Web always needs the proxy because Wattpad sends no CORS headers. Native apps
can reach Wattpad directly, since it has no bot wall.

A metadata fetch is one request, from either a story or a chapter link. An
EPUB adds one zip that holds every chapter.

## Duplicate detection

A chapter link carries the chapter's id, not the story's. The Add screen
therefore checks the library after fetching, against `FicMetadata.source`,
which is always the story URL. It does this for every site.

## Paid Stories

Wattpad serves each locked chapter of a Paid Story as a promotional
placeholder. The EPUB keeps every chapter and replaces each locked one with a
short notice. FicShelf has no Wattpad login, because a login would only unlock
chapters the account had bought.

## Known limitations

- Inline images are dropped from the EPUB.
- Word counts are Wattpad's estimate (characters ÷ 5), which can overstate a
  story's length by up to 13%.
- `my.w.tt` and `w.tt` short links are not supported.
