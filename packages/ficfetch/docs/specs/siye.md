# SIYE (Sink Into Your Eyes) scraping spec

## Supported URLs

- `https://siye.co.uk/viewstory.php?sid=<id>`
- `https://www.siye.co.uk/viewstory.php?sid=<id>`
- Optional trailing `&chapter=<n>` parameters.

Normalized canonical URL: `https://siye.co.uk/viewstory.php?sid=<id>`.

## Note on two-page fetch

The story page (`viewstory.php`) exposes title, author, category, characters,
genres, warnings, rating, completion status, summary, and hit count, but it
does **not** expose word count, chapter count, or publication/update dates.
Those live on the author's story-list page (`viewuser.php?uid=<uid>`) inside a
`<div class="desc">` associated with the story title link.

Therefore the SIYE scraper must:

1. Fetch the story page.
2. Extract the author link (`viewuser.php?uid=<uid>`).
3. Fetch the author page.
4. Locate the title link for the same `sid` and read its sibling `div.desc`.

## Example page

Fetched live on 2026-06-25:

- Story URL: `https://siye.co.uk/viewstory.php?sid=130812`
- Saved snapshot: `test/fixtures/siye_130812.html`
- Author URL: `https://siye.co.uk/viewuser.php?uid=209786`
- Saved snapshot: `test/fixtures/siye_author_130812.html`

### Story page metadata table

Selector: `table[width="95%"]`

```html
<table align="center" width="95%">
  <tr>
    <td align="center" colspan="2">
      <h3>
        What the Room Required
        <br/>
        <font face="verdana" size="1">
          By <a href="viewuser.php?uid=209786">Gin110881</a>
        </font>
      </h3>
    </td>
  </tr>
  <tr>
    <td align="left" valign="top">
      <b>Category:</b> <a href="categories.php?catid=101">SIYE Challenges new</a><br/>
      <b>Characters:</b> Harry/Ginny<br/>
      <b>Genres:</b> Romance<br/>
      <b>Warnings:</b> None<br/>
      <b>Story is Complete</b><br/>
      <b>Rating:</b> G<br/>
      <b>Reviews:</b> <a href="reviews.php?sid=130812&chapid=34420">6</a><br/>
      <b>Summary:</b> First paragraph.<br /><br />
      <i>Second paragraph.</i><br />
      <b>Hitcount:</b> Story Total: 1902
    </td>
  </tr>
</table>
```

The other labels end at the next `<br>`, but the **summary** runs from its
`<b>Summary:</b>` label to the next `<b>` label and may span several
`<br>`-separated paragraphs. It is converted with the shared
[summary text](../../README.md#summary-text) rules.

### Author page extra metadata

Selector: `div.desc` in the row containing the title link.

```html
<div class="desc">
  G -
  <a href="categories.php?catid=101">SIYE Challenges new</a>
  - Romance - Warnings: None - Words: 2192
  <br/>
  Completed: Yes - Chapters: 1 - Published: 2026.02.20 - Updated: 2026.02.20 - Hits: 1903
</div>
```

Parsing: split the text on ` - ` and `\n`/`<br/>`, then look for `Key: value`
pairs.

### Fields

- `title`: from the story page `table h3` text, or from the title link on the
  author page.
- `author`: from `a[href^="viewuser.php?uid="]` in the story page.
- `word_count`: `Words:` value from the author page `div.desc`.
- `chapter_count`: `Chapters:` value from the author page `div.desc`, or fall
  back to counting `a[href^="viewstory.php?sid=<sid>&chapter="]` links on the
  story page.
- `created_date`: `Published:` value, converted from `YYYY.MM.DD` to ISO
  `YYYY-MM-DD`.
- `updated_date`: `Updated:` value, same conversion.
- `status`: `Completed` if `Completed: Yes`, otherwise `In-Progress`.

### Tags (flat normalized list)

Combine from the story page:

- Category (e.g. `SIYE Challenges new`)
- Genres (e.g. `Romance`)
- Warnings (skip if `None`)
- Characters

SIYE characters are listed as `Harry/Ginny`. Normalize pairings:

- `Harry/Ginny` → `Harry Potter/Ginny Weasley` is not always correct; SIYE
  abbreviations vary. For this archive the canonical pairing is Harry/Ginny,
  so keep the slash form as-is unless the token maps to known full names.
- In practice, return `Harry/Ginny` as a relationship tag and optionally expand
  to `Harry Potter` and `Ginny Weasley` if the site convention is known.

For the MVP we will keep the literal `Characters:` value as a relationship tag
and not auto-expand, to avoid wrong assumptions.

## Error cases

- Missing author link or title link → treat as story not found, 404.
- Author page missing `div.desc` → return the fields available from the story
  page and null for the missing fields.

## Full-story fetch (chapter text)

The printable view returns the whole story in one response:
`viewstory.php?action=printable&sid=<id>&textsize=0&chapter=all`
(verified: a story with 11 chapters is 377 KB with `chapter=all` and 35 KB
with `chapter=1`). It has no word count or dates, so metadata still comes from
the story and author pages.

- Each chapter starts with
  `<p class="chaptertitle"><a name="N"></a><h4>Chapter N: Title</h4></p>`. The
  markup is malformed (`<h4>` inside `<p>`), so the scraper splits the raw
  string on that marker instead of walking the DOM. The leading `Chapter N: `
  is stripped from the title.
- Each chapter ends at `<p align="right"><a href="#top">Back to index</a></p>`,
  which also drops the page footer and the disclaimer after `</html>`.
- Text before the first marker (summary header, chapter index) is discarded.
- A page with no markers is treated as a single chapter.

Fixture: `test/fixtures/siye_print_130301.html` (first two chapters).
