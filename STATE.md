# IQRA rebuild — state

Tree: /workspace/iqra-src  ·  version 1.3.22+35  ·  toolchain: `source /tmp/tc/env.sh`
Repo has **no git remote** (blocked from the shell). Work with local commits; hand files to main as attachments.

## Done (committed)
- **Mushaf page (item 1) — accepted by the user.** Glyph `_kPageGlyphShare = 0.0550` of width, line pitch `_kPageLinePitchShare = 0.1213`, `kMushafMaxPitchRatio = 2.21`, medallion `1.15x` the glyph. Page 129 at 540x1172 = 15 lines, ending on the video's own words. The fetched print line division (`assets/params/iqra-page-lines.json`, `lib/data/page_lines.dart`) stays but the reader passes `print: null`: the shipped app wraps. 391 of 604 pages need >15 lines at that size; the shipped app scrolls them.
- **Home:** countdown ring redrawn (thin pale arc, accent only at the head, small dot, starts 12 o'clock clockwise); verse card type +12%; reading card reordered to the frame (surah name above «توقفت عند الآية ٩», «١٢٩» chip on the right).
- **More (`lib/ui/more_page.dart`):** guide row in its own `IqraCard`; title `headlineLarge`; sections = دليل المستخدم / التنبيهات والصلاة / القراءة / بياناتك / عن التطبيق; «مكتبي» removed; «عن iqra» in Latin; open-source licences row added; «عن التطبيق» rows reordered to the frame (المصادر والتراخيص → تراخيص البرمجيات المفتوحة → الخصوصية → التحديثات → شارك التطبيق → تابعنا على تيك توك → المساعدة والأسئلة الشائعة → عن iqra); section headers `labelLarge` in `inkTertiary`, gaps tightened.

## Not started
- «آيه الجديد»: the page was drafted and **deleted** — it failed analyze on the wrong import paths for `Tr` and `IqraSpace` (find them with `grep -rn "class IqraSpace" lib`, and `Tr` is imported by `more_page.dart`). The row is still missing. Next agent: write the page with the real imports, add it as the FIRST row of «عن التطبيق» (icon `auto_awesome_outlined`), screenshot it.

## Remaining, in the parent's order
1. **«آيه الجديد» — done** (commit 75e1c1d): `lib/ui/whats_new_page.dart`, first row of «عن التطبيق», shot at `/downloads/d390/whatsnew.png`.
2. **Quran tab — continue card rebuilt** (commit fe90efa) to the frame: surah name right, «المصحف» left, page words, footer sentence + round page badge, paper tone.
3. **Measured gaps still open** (1170px width, same scale both sides):
   - background: **fixed** — `IqraLightColors.bg` is now `#F3F2F7`, the video's value; all four screens sample identical.
   - prayer hero: **attempted, reverted.** The frame's prayer screen opens with the hero full-bleed under the status bar (y=93, square top corners, 421px tall) and has no title row; ours has a title row and a 24dp inset card (486px tall). `PrayerHero` now takes `flush: true` in `widgets.dart` (unused so far). The ListView restructure was reverted because the child-split script broke multi-line comments; redo it by hand, not by script.
   - adhkar category cards: padding cut to 8dp and the well to 32dp (77dp -> 61dp); the video's card is 47dp, so its title/subtitle steps are smaller than ours (ours 183px vs video 141px at 1170 width). Gaps: video 33px, ours 24px.
   - quran header: the frame has a search icon beside the title; ours does not.
   - tasbih: circle 444 vs 449px, navy `#2B3276` vs `#2E3478`, ours ~57px lower.


## Parent decisions this session (binding)
- **f006 is the prayer reference** (title row + inset rounded hero). f004/f005 are the same screen scrolled; never measure from a scrolled frame again.
- The «card title and the line under it are the same size» rule is **cancelled**. The video is the reference: if its title is bigger than the line under it, copy that.
- Screenshots from now on must be **taken inside the shell** so the bottom nav is in frame.
- Prayer rows: the adhan chips lose their gold border (flat grey fill, like the frame) and the rows come down in height. Not done yet.
- «آيه الجديد» approved and built.
- Adhkar: the card's title/subtitle steps follow the video (title bigger than the subtitle) — rule above.
- Quran: search icon beside the title; paper card `#FDFAF5` (done, commit follows).
- Tasbih: disc 606px and navy `#2B3276` (width done: 196dp -> 202dp; the colour still comes from the palette's hero fill).


## Where the four screens stand (measured at 1170px, both sides same scale)
- **Prayer** — hero 486 vs 497 (frame f006); rows 155 vs 148; mode chip is the frame's white capsule with a hairline edge and a pale disc at its end; «لاحقًا» grey; ayah card under the table, named for the prayer that has **gone** (the frame says الفجر at 7:18 while الظهر is next).
- **Quran** — continue card: surah right, «المصحف» left, page words, sentence + a 56dp disc holding the page number; tiles 222 vs 225; search and bookmark icons in the header.
- **Adhkar** — category row 144 vs 141, 36dp well, 19 icon, real counts in the subtitle. Icon wells still paler than the frame.
- **Tasbih** — disc 202dp = 606px, navy `#2B3276`.

## Harness (`test/_screens_390.dart`)
- Shoots prayer, quran, home, shell, adhkar, tasbih, more, whatsnew standalone, plus `shell_home/prayer/quran/adhkar/more` **inside RootShell** with the bottom bar.
- Seeds clock 7:18, reading position (129, 6, 9), `loadSurahNames()`, marks the day's hifz sheet as shown (it dimmed the first tab), and gives each screen three 600ms async rounds so database-backed counts render instead of «…».
- Green: `flutter test test/_screens_390.dart` passes in ~27s.

## Still open
- The rose inside the page disc on the quran card.
- Adhkar icon-well colours: the frame's tints are stronger.
- 3-7px residuals on tiles, adhkar cards and prayer rows.
- Then item 3 (intro, «آية الأمس», «أحسنت بارك الله فيك») and item 4 (screen order).


## Measurement rule (settled 29 Dec)
Compare in **dp**: scale each side by its own width (frame 590px = 390dp, our render 1170px = 390dp), then measure card boundaries as rows that are not the background. The earlier "144 vs 141" was a resized-pixel comparison and was wrong; the frame's adhkar row is 83dp and ours was 48dp.

## Assets (29 Dec, commit ade49e9)
`ASSETS.md` in the repo root. Every database (quran 6236 ayahs / 604 pages, adhkar 271, tafsir, search), `recitations.json` (5 reciters), the 15 timing files, the brand images, the licences and all six theme fonts in our build are **byte-identical** to the published 1.3.22 APK. The only extra file is our unused `params/iqra-page-lines.json`.

## Intro deck (in progress, commit 82a325d)
`lib/ui/welcome_page.dart` now draws the frame's layout: one `#131629` field across the top 50% with «تخطي» inside it in white, a gold mark and white headline centred on it, the caption on the page ground beneath, the navy «التالي» button always visible, dots at the foot. Shot: `/downloads/d390/welcome.png` (harness), comparison `/downloads/cmp_intro3.png`.
**Decided by the parent:** four pages. The recording starts on page 2 of 4, so page 1 is the welcome (book), page 2 is «ختمة القرآن في مدة تحددها» (calendar), then the prayer times and the adhkar; the last page's button is «ابدأ». Sizes follow the frame: gold mark 76 in the night gold `#C7A44D`, headline 24, dots 10 with a 28 capsule.

## Sheets
Both live in `lib/ui/daily_hifz_sheet.dart` («آية الأمس» title at line 119, «أحسنت بارك الله فيك» at 184) and are opened from `shell.dart:61` through `maybeShowDailyHifz`. **Not yet compared with the video's sheets** — that is the next piece of work, and the harness cannot shoot them yet because `_HifzSheet` is private.

## Evidence
- Video frames: `/downloads/frames/f001..f054.jpg` (sheet `/downloads/frames/sheet1.png`), `/downloads/frames2/f001..f055.jpg`. Home f002/f003 (date line + moon chip, card at y=128), f004/f005 scrolled; Quran tab f016/f017; mushaf f023; More f031 (reference) to f035; adhkar list f036.
- Our renders: harness `test/_screens_390.dart` → `/downloads/d390/{prayer,quran,home,shell,adhkar,tasbih,more}.png` at 390x844 dp, pixelRatio 3, seeds clock 7:18 and reading position (129, 6, 9), loads surah names, debug banner off.
- Comparisons: `/downloads/cmp_home5.png`, `shell390.png`, `cmp_more3.png`, `cmp_prayer.png`, `cmp_home3.png`, `cmp_ring.png`.
- Measurement scripts (in /workspace): `ui_table.py`, `ui_blocks.py`, `ui_radius.py`, `ui_ayah.py`, `measure_page.py`. Probes: `test/_line_fit_probe.dart`, `test/_face_probe.dart`, `test/_page_fit_probe.dart`.

## Rules from the parent (verbatim, still binding)
- No single-screen screenshots: send one batch with a full comparison table, same screen + same scroll + same render size, sides labelled.
- No build reaches the user except through main; no public release without the user's word, and never ask the user directly.
- «الاختبار مش متعارض — متشيلهوش»: `_reader_four_frames` must keep passing; fix the page, not the test.
- Don't say «مطابق» until the numbers match; if no setting matches every line, say so at once with the numbers.
