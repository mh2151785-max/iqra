# Open defects

Things that are wrong and known, written down so the next pass cannot lose them.

## 1. Nothing asserts that the drawn mushaf text is the stored text

**What is wrong.** The one thing this app must never get wrong is the text of the
Quran on the screen. There is no test that compares what the reader draws with
what the database holds.

What exists instead, all of it in `test/`:

- `_drawn_text_test.dart` renders **two** pages (300 and 585) and *prints* the
  drawn and stored strings with a character diff count. It asserts nothing, and
  on this box it does not finish: it ends in "did not complete" after the first
  page.
- `_alerts_shot_test.dart` prints the same comparison for page 585 only.
- `_page565_test.dart` renders page 565 as a frame.

`fill_audit_test` and `alignment_sweep_test` check that text **fits** a page and
does not overflow. That is a different question: text can fit perfectly and
still be the wrong text.

**Why it matters.** A font, a shaping rule, a truncation or a wrong join could
put wrong glyphs on a page and every gate in the release would still pass,
because the gates read the APK's strings and assets, not the page. The 2 January
release (1.3.51) changed where the basmalah header is read from - it now comes
from 1:1 rather than from each row - and shipped with no assertion that the page
still draws the stored text.

**What to build.** A test that walks all 604 pages, renders each, and asserts
that the drawn text equals the stored text for that page, with a per-page
failure message naming the page and the first differing character. It has to be
sharded to run inside this box's call limit: the pages split into groups of
about forty, one test per page, and the whole set run at release time rather
than on every edit.

**Where.** `test/drawn_text_pages_test.dart`, replacing the printout in
`_drawn_text_test.dart`.
