# Wattpad Integration Spec

FicShelf imports Wattpad stories through ficfetch's `wattpad.dart`, using
Wattpad's private JSON API. Endpoints, payloads and measurements are in
[packages/ficfetch/docs/specs/wattpad.md](../../packages/ficfetch/docs/specs/wattpad.md).

## Policy

Wattpad offers no public API, its Terms of Service say "Don't scrape
Wattpad", and `robots.txt` disallows `/apiv2/*`, which serves chapter text.
FicShelf supports it anyway, as FanFicFare and others do, keeping traffic to
what a reader causes: one metadata request per lookup and one more for an
EPUB.

## Architecture

- **Sources:** the device and the FicShelf proxy follow the usual convention:
  raced when "Fetch from all sources at once" is on, otherwise device first,
  then proxy. FicHub does not support Wattpad and is never asked; the source
  picker hides it for Wattpad links.
- **Proxy:** web needs it, because Wattpad sends no CORS headers. Native
  reaches Wattpad directly; there is no bot wall.
- **Requests:** a metadata fetch is one request, from a story or a chapter
  link. An EPUB is that request plus one zip holding every chapter.

## Duplicate detection

A chapter link carries the chapter's id, not the story's, so the Add screen
checks the library only after fetching, against `FicMetadata.source`, which is
always the story URL. That check applies to every site.

## Paid Stories

Without a purchase, locked chapters of a Paid Story are Wattpad's promotional
placeholder. The EPUB keeps every chapter and replaces each locked one with a
short notice. There is no login: it would only unlock chapters the account
had bought.

## Known limitations

- Inline images are dropped from the EPUB.
- Word counts are Wattpad's estimate (characters ÷ 5), which can overstate a
  story's length by up to 13%.
- `my.w.tt` and `w.tt` short links are not supported.
