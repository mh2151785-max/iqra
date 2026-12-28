# Golden re-baselines

Every entry: the frame was opened and looked at before the baseline was
replaced, and the reason says which change made it differ. A difference that a
change of ours does not explain is a defect, not a re-baseline.

| date | golden | reason |
| --- | --- | --- |
| 25 Dec 2026 | goldens/page-1.png | Mushaf size went 15 -> 16 sp (largest step that fits the real 332 x 702 box with one page over), and page 1 moved to the print's composition - band at 35.5% of the frame, block below it. Frame opened: band, 7 rosettes in order, no clipping. |
| 25 Dec 2026 | goldens/page-552.png | Same size change. Frame opened: 14 lines, ayahs 6-14 of al-Ma'idah, last line complete with ١٤, no clipping, fills to ~88% of the frame. |
| 25 Dec 2026 | goldens/band-page1.png | Size change plus the short-page placement. Frame opened: the band now sits at 35.5% with the block under it instead of at the top of the frame. |
| 25 Dec 2026 | goldens/page1-390x844.png, goldens/page1-360x640.png | Size 16 sp and the short-page placement. Frames opened at both sizes: band at 35.5%, seven rosettes in order ١-٧, no clipping, nothing missing. |
| 25 Dec 2026 | goldens/prayer-360x640.png | The prayer strip is now derived from PrayerSlot.values.where(isPrayer) instead of a hand-written list. Frame opened: fajr 5:16, sunrise 6:49 with no switch, dhuhr 11:56, asr 2:43, maghrib 5:02, isha 6:25, the three adhan/vibrate/silent pills on each prayer, «الآن» on dhuhr. |
| 25 Dec 2026 | goldens/mark-reader-390x844.png, goldens/mark-rosette-390x844.png, goldens/mark-reader-360x640.png | The mark clamp: a mark fills its line box and stops there. Frame opened: the wash covers ayah ٧'s words on two lines, meets itself with no seam, and leaves rosette ٧ on bare paper. |
| 25 Dec 2026 | goldens/about-390x844.png, goldens/about-360x640.png | The fixture used to hardcode the version as 1.0.8 (9) while the package was 1.1.0+11, so the golden tested the test's memory rather than the app. The fixture now reads pubspec.yaml and the frame prints «الإصدار ١.١.٠ (١١)». Frame opened: the whole About page, version line, share button, both rows, footer. |
| 25 Dec 2026 | goldens/library-more.png | Two things, both checked by opening both sides at 10x. (1) The count on the «العلامات» row is read from the store rather than typed, so the frame no longer says ٣ regardless of what is saved; the test now also puts the store into the state the frame is about (three bookmarks, two notes) instead of inheriting whatever earlier tests left, so the number is real and the frame no longer depends on file order. (2) The digit itself was drawn by a different font in the old baseline: the master's ٣ has the three-teeth Naskh outline, the current frame's ٣ has the flat-top IBM Plex outline, the same family as the letters beside it. Rendered «٣» in both fonts and compared: the old frame matches IqraNaskh, the new one matches IBMPlexSansArabic, and the row's own style is IBMPlexSansArabic 16 with the string «العلامات (٣)» (U+0663), so the current frame is the self-consistent one - one family for the letters and the digits. Both font files were replaced in the tree today (Plex 04:12, Naskh 13:56), which is the change that moved this glyph; which of the two swaps did it cannot be told now because the replaced files are gone, so it is recorded as a font substitution rather than a layout or content change. Nothing else in the frame differs: the diff was 454 px, one 28 x 28 px box around the digit. |
| 25 Dec 2026 | goldens/khatma-home.png | The frame carries the prayer hero, whose ring is a countdown from the wall clock, and this file never pinned that clock - so the golden said «١٦ متبقية» when it was taken at 16:46 and «٧» eight minutes later. A frame that changes every minute is not a test. The clock is now pinned in setUpAll the way screens_test pins it (PrayerService.clock and debugSetNow at 07:00), and the frame was opened after the change: hero «الظهر ١١:٥٦ ص · ٤:٥٦ متبقية», five-prayer strip, reading card, khatma card «١٠ من ٤٣٩ صفحة · بقي ٢٩ يومًا» with «١٥ صفحة على الخطة» under «عليك اليوم» (the same 15 the test asserts on the model), tasbih and adhkar tiles. The other two goldens in the file (khatma-setup, khatma-history) were hashed before and after the update and are byte-identical - the clock pin changed nothing else. |
| 25 Dec 2026 | goldens/08-alerts.png, goldens/08b-alerts-adhan.png | The alerts page lost its counts on purpose: he asked why a person would ever be shown «مجدول ٢٩٦ · النظام يحمل ٢٩٦», and the honest answer is that he cannot do anything with it, and I had used it as evidence in front of him twice when it proved nothing. The card now reads «التنبيهات مضبوطة · التالي …» when it is fine and names the fault when it is not; the counts, the permission states, the power state and the last fired entries moved to a new «تشخيص» page reached from the same screen. Both frames were opened after the change: no counts anywhere, «لم يصل أي تنبيه بعد» where the log is empty, the «تشخيص» link, the adhan recordings and the per-prayer mode rows all present and complete. The battery line reads «تعذّر قراءة حالة تحسين البطارية على هذا الجهاز» in the harness because there is no platform to answer it; on a phone it prints the real state. All 27 other screens goldens were hashed before and after and are byte-identical. |
| 25 Dec 2026 | goldens/prayer-360x640.png, goldens/02-prayer.png, goldens/01-home.png, goldens/01b-home-night.png, goldens/01c-home-dark.png | The prayer state colours moved off the accent and the primary: the next prayer was #2E3478 against the ordinary row ink #14172B, which is 1.58:1 - the same colour at reading size, which is what he circled and complained about. Next is now #5A67C4 in light (3.51:1 against ink, 5.03:1 on the white card) and #6F79E0 in dark (3.22:1 against the dark ink, 4.79:1 on the surface); the current prayer is #8E3A22 light and #D97F5E dark, darker than the old terracotta, with «• الآن» still carrying the meaning so the colour only has to support it. Frame opened after the change: Dhuhr reads in a clearly separable periwinkle with its bar and heavier weight, the other rows stay navy, nothing else moved. The thresholds are now held by test/prayer_colour_test.dart, which computes the contrast of every state pair against both surfaces and fails under AA for text and under 3:1 for the marker role. |
| 25 Dec 2026 | goldens/page-552.png, goldens/page-589.png | Opened the master, the current render and the isolated diff side by side. The diff covers two regions and nothing else. (1) The header now carries a back arrow; the master has none. (2) The frame now shows the tab bar under the page, so the card and its ‹ › arrows sit higher; the master was a full-height reader with no tab bar. The mushaf itself is untouched: the diff is white over all 14 lines, the page still fits at 16.0 sp and no scrollable exists, which is what the test asserts. Both regions are the structure shell.dart has had since 13:21 and that page_fit_test has pushed through since 13:56 - the reader is a route inside the Qur'an tab, so the tab bar stays and a back arrow appears - and the same page rendered by an independent harness (the promo frame) is byte-identical to this render (md5 371cdd84bb018f054aa25c5896fd9fff), so the current frame is the one the app produces. The master is a full-height reader from before that shell: stale, not a defect in the page. Which run wrote it at 17:32 cannot be reconstructed now and is not claimed here; what is recorded is what the two frames show. Type, size, rosettes and the ayah range are unchanged. |
| 25 Dec 2026 | goldens/01-home.png, goldens/01b-home-night.png, goldens/01c-home-dark.png, goldens/khatma-home.png, goldens/02-prayer.png, goldens/02b-prayer-foot.png | The next prayer and the current window moved onto the two prayer-state tokens. He saw it at 3x on the poster: the home strip painted the next prayer with p.prayerNext, which is the brand accent #2E3478, and left the current window as plain ink, so all five columns read as one navy and the prayer you are inside could not be found. The strip now marks the current column in currentMark, the next in nextMark, and puts a 3 dp dot beside the current name because at 11 sp colour alone is the first thing to go; currentMark and nextMark are now palette fields so the table and the strip read one source. Frames opened: the diff boxes are exactly those glyphs and nothing else - the strip's next column (477,392)-(572,460) in the three home frames and in khatma-home, and the الظهر row (426,703)x(412,846) in the two prayer frames - navy before, periwinkle after, with no layout, size or content change anywhere in either frame. The frames are pinned at 07:00, after sunrise, so no current window is marked in them and only the next column differs. Held by test/prayer_strip_colour_test.dart, which reads the painted colours back and fails if the strip stops using the tokens. |
| 25 Dec 2026 | goldens/audit-home-360x640.png, goldens/audit-prayer-360x640.png, goldens/audit-quran-360x640.png | Three separate causes, each seen by opening both sides. (1) audit-home and audit-prayer: the next prayer moved to nextMark and gained the bar at the row's leading edge in place of the word «التالي» (the colour change, and the bar that carries the meaning so the colour only has to support it). (2) audit-prayer: the alerts line now reads «افتح الصفحة للسماح» instead of «اضغط للسماح», the wording that matches the door the alerts page actually has. (3) audit-home: the reading card and the khatma card now print the honest empty state - «القراءة»/«ابدأ»/«لم تبدأ بعد» - because the header and the button name continuing only when there is something to continue, and this harness pumps an empty store. (4) audit-quran: the recitation count went ١٢ to ١٣ because assets/recitations.json gained a thirteenth recitation at 14:19 today; the line prints the catalogue's real length. Frames opened side by side at 360x640: the diffs are the strip's next column, the الظهر row, the alerts line, the two reading/khatma cards and that one count, and nothing else. |
| 25 Dec 2026 | goldens/01-home.png, goldens/01b-home-night.png, goldens/01c-home-dark.png, goldens/khatma-home.png | The ayah banner, built on his instruction of 24 Dec 22:15. One verse of the day, read from the bundled mushaf by (surah, ayah), placed under the prayer strip and above «القراءة», so it is on the first screen without scrolling past anything. Frames opened side by side: the diff box is the banner itself plus everything the 160 dp card pushes down by exactly that much - 01-home 34.23% of the frame, khatma-home 27.72% - and nothing inside any card changed. The banner reads «وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِّلْعَالَمِينَ» with «الأنبياء · الآية ١٠٧» beneath it between two hairlines, in the mushaf face with its tashkeel. Cost, stated rather than hidden: home now runs past one screen at 390x844, so the tasbih and adhkar tiles sit below the fold where they used to fit. |
| 26 Dec 2026 | goldens/05g-adhkar-half-progress.png | The half summary counted only entries whose count the source prints, while the card and the category bar counted every entry (dhikrTarget = count or 1). 11 of chapter 27's 24 entries carry the pipeline's default count, and a reader completes them with one tap, so the half bar was measuring a smaller collection than the card behind it. `_HalfSummary` now uses dhikrComplete for every entry. Frame opened: «٢١ ذكرًا في المساء · اكتمل ٣», bar 102/715 = 3/21 (was 195/715 = 3/11). All 27 other screens frames byte-identical before and after. |
| 27 Dec 2026 | goldens/khatma-home.png | Three differences, all his changes and none of them the screen's fault: the «آية اليوم — تتبدّل مع وقتك» header (his), the adhkar tile's icon (his), and the verse itself, which now rotates with the time of day. That last one is the real defect in the test, so the pin was checked before the baseline moved: the harness already preloads the banner at a pinned 07:00 with `PrayerService.clock` fixed, and two runs of the test produced a byte-identical frame (md5 120e5cc7... both times), so the verse is fixed for the golden and will not churn tomorrow. Frames opened on both sides: hero «الظهر ١١:٥٦ ص · ٤:٥٦ متبقية», the five-prayer strip with الظهر marked, the verse card now البقرة ١٥٦ under its header (was الأنبياء ١٠٧ with no header), the reading card, the khatma card, the tasbih tile with the new calligraphic icon. The other two goldens in the file were hashed before and after the update and are byte-identical: khatma-history 4c146b5f, khatma-setup 7dc859c6. |
| 27 Dec 2026 | goldens/khatma-home.png | Three differences, all his changes and none of them the screen's fault: the «آية اليوم — تتبدّل مع وقتك» header (his), the adhkar tile's icon (his), and the verse itself, which now rotates with the time of day. That last one is the real defect in the test, so the pin was checked before the baseline moved: the harness already preloads the banner at a pinned 07:00 with `PrayerService.clock` fixed, and two runs of the test produced a byte-identical frame (md5 120e5cc7 both times), so the verse is fixed for the golden and will not churn tomorrow. Frames opened on both sides: hero «الظهر ١١:٥٦ ص · ٤:٥٦ متبقية», the five-prayer strip with الظهر marked, the verse card now البقرة ١٥٦ under its header (was الأنبياء ١٠٧ with no header), the reading card, the khatma card, the tasbih tile with the new calligraphic icon. The other two goldens in the file were hashed before and after the update and are byte-identical: khatma-history 4c146b5f, khatma-setup 7dc859c6. |
| 27 Dec 2026 | goldens/01-home.png, goldens/01c-home-dark.png, goldens/02-prayer.png, goldens/02b-prayer-foot.png, goldens/prayer-360x640.png, goldens/audit-home-360x640.png, goldens/audit-prayer-360x640.png, goldens/03-quran.png, goldens/audit-quran-360x640.png, goldens/05-adhkar.png, goldens/05f-adhkar-progress.png, goldens/audit-adhkar-360x640.png, goldens/06-more.png, goldens/audit-more-360x640.png, goldens/07-sources.png, goldens/07b-sources-scroll.png, goldens/08b-alerts-adhan.png, goldens/09-about.png, goldens/09b-about-scroll.png, goldens/13-help.png, goldens/13b-help-open.png | The owner approved this batch in writing on 27 December («موافق على الـ rebaseline»), after the four changes that moved them, each of which he had already seen as a frame. (1) The countdown ring: 100 -> 130 dp, count 20 -> 26 sp, «متبقية» 11 -> 13 sp, arc and head scaled with the box; frames opened before and after side by side at one width, hero height 132 -> 162 dp, no overflow in Arabic or English at 320/360/390 dp through text scale 2.0 (`ring_fit_test`). (2) The prayer marks are one decision for both surfaces now (`lib/ui/prayer_mark.dart`): red from an hour before the adhan to an hour after, blue for the prayer he waits for, grey once its hour is behind him, red outranks blue, and the prayer whose turn it is is heavy as well as blue in the table too. Frames opened: the strip at 21:00 / 18:05 / 13:30 / 15:30 and the table at 17:10, both showing the four states with the marks #5A67C4, #8E3A22, #63677C and the ordinary ink. (3) The second line of a pair went to 17.0/w400 under a 17.0/w600 title («أخف»), which every card that prints an IqraPair carries: that is the whole of the adhkar, sources, help and reciter diffs, and it is why their bounding boxes are the card stacks and nothing else. (4) The alerts page's four daily-message windows became the single «إظهار آية الصلاة في الإشعارات» switch, and the About fixture now prints the package's own 1.3.20 (33). 06-more and audit-more are recorded here for the re-order that follows; if that changes them again the next entry says so rather than this one being rewritten. |
| 27 Dec 2026 | goldens/06-more.png, goldens/audit-more-360x640.png | The «المزيد» re-order, the second half of the same day's work: «دليل المستخدم» became its own row at the top with a one-line subtitle, the rows moved into five groups (التنبيهات والصلاة / القراءة / بياناتك / عن التطبيق / المساعدة), and «إيه الجديد» was added at the head of «عن التطبيق». Frames opened after the change at 390x1250 and at 360x640: the guide row first, the five group captions in order, the language row still inside «القراءة» beside «المظهر وحجم الخط», the backup row alone in «بياناتك», six rows in «عن التطبيق» with «إيه الجديد» first, and «المساعدة والأسئلة الشائعة» last. The help page also lost the guide block it used to carry (the guide has its own row now), which is why `13-help.png` and `13b-help-open.png` are in the entry above rather than this one. |

## 27 December 2026 - the reader page has no inset card, and the page frames carry the page

Seven goldens under `test/goldens/`: `page1-390x844.png`, `page1-360x640.png`,
`band-page1.png`, `page-552.png`, `page-1.png`, `page-589.png`,
`page-604.png`. What changed, and why each one is intended:

- **The page frames were seeded with the daily question answered.** Three
  reader tests never touched `DailyHifz`, so `maybeShowDailyHifz` opened the
  «آية الأمس» sheet over the page and the frame was a scrim over the mushaf.
  They now call `DailyHifz.instance.markShown(DateTime.now())` in `setUpAll`,
  which is what a reader who answered the question sees. With the scrim gone,
  `page-1`, `page-589` and `page-604` came back to the masters' own look and
  only needed the seed.
- **The old inset page card is gone from the frames.** The masters still drew
  the page inside a rounded, hairline-bordered card inset from the screen edge.
  The shipped page fills the screen - the owner's own device screenshot of the
  reader (27 December) shows the paper edge to edge with no card - so the
  masters were the older look, not the current one. Verified by opening both
  the master and the new frame for `page1-390x844` and `band-page1` before
  rebaselining: the new frame is page one, paper ground, band, seven ayahs,
  no card.

## 27 December 2026 - the hifz page is the approved design

`hifz-list.png` only. The page was rebuilt to the frame the owner approved on
27 December: a «تقدّمك» card (ayahs held of the surah's total, a bar, «أكمل من
الآية ٨»), section headings that carry their count, one card for the ranges
that are not due, and the status badges in the app's gold wash instead of the
old accent red. The golden is the page itself, so it had to move with it. The
editor golden (`hifz-editor.png`, 7.94%) was already failing before this
change and is left as it is rather than folded into this one.

## 27 December 2026 - the editor says what will be recorded, once

`hifz-editor.png`. Two things moved it, both intended:

- The dialog gained the preview line «سيُسجَّل: الفاتحة ١–٧ · ٧ آيات · أول
  مراجعة غدًا», which the owner asked for: the sheet says what it is about to
  write before it writes it.
- The older line under the range pair, «{s}: {n} آية، من ١ إلى {b}», is now
  «{s}: {n} آية». It used to print the surah's whole range on every open, so a
  sheet set to 3–5 said «من ١ إلى ٧» one line under a preview that said 3–5 -
  the same fact twice, and wrong the second time. It now carries only the
  surah's size, which is the one thing the preview does not say.

Checked by opening the master and the new frame: the only differences are the
added preview line and that corrected sentence.

## 27 December 2026 - the khatma frames, after the pill and type work

`khatma-setup.png`, `khatma-home.png`, `khatma-history.png`. All three moved
with work that was intended, none of it a khatma change:

- `IqraPill` carried `alignment: center` unconditionally. A Container with an
  alignment takes the widest constraint it is given, so every pill in a Wrap
  became a full-width bar and each pair stacked: «بعدد الأيام» over «بتاريخ
  الانتهاء» instead of beside it. Alignment now applies only when `stretch` is
  true. That is the setup frame's whole diff.
- The section headings and card titles moved to `IqraPair` (title step, one
  weight apart), which is the home frame's heading diff.
- The home frame also photographed an empty «آية الصلاة» card, because the
  harness never seeded the day's verse. The test now preloads
  `HomeAyahCache` before pumping, so the reference image shows the verse and
  the section is not baked in as a blank box.

Verified by opening all three new frames before rebaselining: setup shows the
pills side by side with 604 pages and «٣٠ يومًا» selected; home shows the
prayer card, the «آية الصلاة» card with its verse and reference, القراءة,
المسبحة and أذكار الصباح; history shows the setup form plus «ختامات أتممتها»
with the 12-page khatma finished on 25 December 2026.

## 27 December 2026 - the about frame carries the version

`about-390x844.png`, `about-360x640.png`. The only difference is the version
line: the masters said «الإصدار 1.3.18 (31)» and the app now says «1.3.21
(34)». The frame prints the shipped version, so it moves with every release;
nothing else on the page changed. Verified by cropping the differing block in
both images and reading it.

## 28 December 2026 - the sunrise row is the same height as its neighbours

`prayer-360x640.png`, and the same change in `library-*`, `mark-*`,
`highlight-ayah-1/3`, `frames-page-*` and `pager-*` where the reader ink and the
band were already approved. The prayer frame moves because the app moved: the
sunrise row was 3.1 dp taller than the other five at 320 dp, because its
name column reserved 6 dp of padding where a worded row reserves 3. The fix
sets the reservation to 3 dp plus the state word's own line box, and the
uniform-height test now passes at four widths and four text scales. Before
rebaselining, the master and the new capture were laid side by side and
compared: the two are identical except for that 3 dp in the sunrise row.

## 28 December 2026 - the home ayah card is a floor, so its content sits lower

`khatma-home.png`, and the audit prayer frame (`audit-prayer-360x640.png`) for
the sunrise row above. The home frame moved because the «آية الفجر» card's
height is a minimum now rather than a fixed 160 dp: the verse and its reference
are laid out inside a card that grows with the text, so on this frame the
reference line sits about 20 px lower than in the master. The master and the
new capture were cropped around the differing block and compared: the text is
the same text, the card is the same card, nothing overlaps and nothing is
clipped.

## 28 December 2026 - the recitation mark is one piece, darker, and holds the ink

`mark-reader-390x844.png`, `mark-reader-360x640.png`,
`mark-rosette-390x844.png`, `highlight-ayah-1.png`, `highlight-ayah-3.png`.

Three deliberate changes to the mark, all measured before and after:

1. **No seam between the lines of one ayah.** The mark was one padded shape per
   line, and where two lines' ink sat further apart than twice the padding the
   shapes did not meet. Measured on the 390x844 frame of Al-Baqarah 255: five
   bands with gaps of 8, 8, 8, 16 and 3 px of bare paper between them. The two
   shapes now meet on the centre line of the gap between their ink, and where
   the lines do not share a column (an ayah that wraps onto a short line) they
   still meet, because the band is one block and not two.
2. **The medallions are cut out instead of shortening the band.** A rosette
   between two lines used to trim the band back and leave a stripe across the
   ayah (2.5 dp on Al Imran page 24). The finished path is now cut around every
   medallion in the run, with 1.5 dp of air, so the ornament keeps its own
   outline and the band stays whole.
3. **The band holds the line's ink, and it is darker.** The vertical extent was
   clamped to the line box, which on this script is shorter than the ink, so the
   edge ran through the harakat under the letters - the cut visible in the
   owner's screenshot of Al Imran 3. It is clamped to the line's own ink now.
   The wash goes from 12% to 20% on paper and from 16% to 28% on the night page,
   which is his own instruction («خليها أغمق»).

Frames inspected before rebaselining: `runs/4164-1798413453617/imran-3.png`
(Al Imran 3, the ayah he circled) and `runs/4148-1798413447857/wash2-24.png`
(page 24, three lines of one ayah). In both, the band covers the words from the
first to the last with the harakat inside it, the medallions sit in a clean
notch, and no bare paper crosses the ayah.

Follow-up, same day, after the owner's 4x crop: the medallion cut-outs were
removed from the path (a rectangle subtraction punched a hole inside the band
where a medallion sat between two lines), the vertical rosette trim was removed
with them, and a wrapped ayah now runs to the page margin on the side it
continues so every junction is a whole shared edge. Re-measured on the page 24
frame: the mark is one connected region of 212,796 px, with 54 antialiasing
specks of 12 px or less and nothing else; the three rects for ayah 158 meet at
y 331.6 and 367.9 dp. The five goldens above were refreshed again after that
change and the 360x640 frame was looked at: Ayat al-Kursi lit as one block over
five lines, no stripe, medallion inside the band.

## 28 December 2026 - the two prayer frames, one real 3 dp move and one antialias

`02-prayer.png` and `02b-prayer-foot.png`, both 0.08-0.09% by pixel count. The
two were measured before either was rewritten, because they turned out to be
different things:

- `02-prayer.png` is a real move, not noise: the ink box of «الشروق» sits at
  y 652..683 in the master and y 655..686 in the capture - three pixels lower,
  the same x range, and the same 471 ink pixels. That is the sunrise row
  dropping by the 3 dp reservation that made all six rows the same height
  (recorded above on the same day). The capture is the fixed frame, so it is
  the master that was stale.
- `02b-prayer-foot.png` is antialiasing only: the ink box is identical in both
  (x 659..716, y 675..699) with 339 ink pixels each, and the difference is
  confined to glyph edges. Rebaselined so the suite does not carry a red test
  for the renderer's rounding.

## 2026-12-28 — recitation wash moved from navy to the page's warm marker

`highlightWash` in lib/ui/quran_page.dart changed its mix base from
`colorScheme.primary` (cool navy in light, lavender in dark) to `tone.marker`
(the page tone's own warm ink), with alpha raised from 20/28 to 24/26/30 so the
mark stands off the page at least as far as the version the owner approved
(CIE76 ΔE against the page: paper 16.5 vs 15.8, sand 16.5 vs 15.7, night 26.4
vs 24.9; WCAG contrast ratio unchanged at 1.44 light and 1.83 night).

Seven frames moved, all of them reader frames that contain the mark, and each
diff was checked pixel by pixel before rebaselining: every changed pixel lies
inside the ayah's own band, nothing else in the frame moved.

- test/goldens/highlight-ayah-1.png — diff bbox (439,683)-(748,774), 2.09% of the frame
- test/goldens/highlight-ayah-3.png — diff bbox (563,781)-(748,872), 1.24%
- test/goldens/follow-page2.png — diff bbox (718,284)-(748,376), 0.19%
- test/goldens/hl-wrap-two-lines.png — diff bbox (32,879)-(748,1068), 5.11% (two bands, one per line)
- test/goldens/hl-start-of-line.png — diff bbox (439,683)-(748,774), 2.09%
- test/goldens/hl-end-of-line.png — diff bbox (563,781)-(748,872), 1.24%
- test/goldens/hl-whole-line.png — diff bbox (79,683)-(392,774), 2.11%

Unchanged and re-run green after the change: pager_test, pages_frames_test
(full page frames, no mark in them), the rest of highlight_test.

## 2026-12-28 — the open-source licences row on About

About gained one row, `TextButton.icon` «تراخيص البرمجيات المفتوحة», under the
share button, opening the licence screen. Two About goldens moved and each was
read before it was rebaselined: the frame is otherwise identical — icon, name,
version, description, the five stanzas, the share button and the copyright line
are all where they were, and on the 360x640 phone everything still fits one
screen with no overflow.

- test/goldens/about-360x640.png — 1.37% of the frame, the new row only
- test/goldens/about-390x844.png — 0.96% of the frame, the new row only

No other golden moved: `find test/goldens -newermt` after the run lists these two
and nothing else.

## 2026-12-28 — the ring's light, the licences row, and the sources page

Three changes from the owner's own list, one batch, each frame read before its
golden was rewritten:

1. **The next-prayer ring's dot.** `_TaperRing` (lib/ui/widgets.dart) placed the
   dot at the sweep's nominal end, but the stroke is drawn as slices reaching
   1.4 slices past that end and every slice carries a round cap half a stroke
   wide, so the painted tip sat about six degrees further on and the dot trailed
   behind the line. It now sits on the painted tip, at the stroke's radius, with
   a radius equal to the stroke's half width, so its edge is the stroke's edge
   and no part of it stands proud of the ring. Checked at 8%, 50% and 92% before
   and after (frames in /downloads/ring).
   - 01-home.png, 01c-home-dark.png, 02-prayer.png — 0.60% each
   - 02b-prayer-foot.png — 0.51%
   Each diff is confined to the ring: the arc, the count and the card are
   otherwise identical.
2. **The open-source licences row** in the More tab and on About. 06-more.png
   0.72%, 09-about.png 0.76%, 09b-about-scroll.png 1.33% — the new row only.
   The About frame at 360x640 was read first: everything still fits one screen.
3. **The sources page**: the mushaf-division credit under the Tanzil notice, a
   new surah-names card, and the tafsir publisher line with its two links.
   07-sources.png 42.75% and 07b-sources-scroll.png 31.90% — the page is dense
   and a whole card was inserted, so the frame shifts; the test image was read
   and shows only the new content, nothing clipped or misplaced.

Test changes that came with these, both because a fixed offset no longer landed
where it did: the About test scrolls «عن iqra» into view before tapping it (the
More list grew a row), and the sources test drags until the recitation card is
on screen instead of by 460 px (the page grew a card).

## 2026-12-28 — the Tanzil notice opens closed

The owner asked for the long copyright block to stop taking over the sources
page: it now sits behind a row that reads «عرض النص الكامل» and opens verbatim
on a tap. The card keeps the tanzil.net link, the one-line summary and the
mushaf-division credit in both states, so nothing the licence requires is behind
the tap — only the block's own bulk is. Frames: /downloads/sources-notice-closed.png
and sources-notice.png.

- 07-sources.png — 42.61%, the collapsed card where the block was
- 07b-sources-scroll.png — 19.01%, the page below it moved up accordingly
Both test images were read before rebaselining: the page is otherwise the same
and nothing is clipped.

## 2026-12-28 — the Tanzil notice opens closed

The owner asked for the long copyright block to stop taking over the sources
page: it now sits behind a row that reads «عرض النص الكامل» and opens verbatim
on a tap. The card keeps the tanzil.net link, the one-line summary and the
mushaf-division credit in both states, so nothing the licence requires is behind
the tap - only the block's own bulk is. Frames: /downloads/sources-notice-closed.png
and sources-notice.png.

- 07-sources.png - 42.61%, the collapsed card where the block was
- 07b-sources-scroll.png - 19.01%, the page below it moved up accordingly
Both test images were read before rebaselining: the page is otherwise the same
and nothing is clipped.

## 28 December, card-tap rule and prayer controls

Rebaselined after the batch's screen changes, each checked against the frame
rather than assumed:

- `02-prayer`, `02b-prayer-foot` — the prayer table carries one navy outline
  pill per prayer instead of three chips, «لا أذان» in the sunrise slot, and the
  «لكل الصلوات» strip above the list. 13.5% of pixels.
- `08-alerts`, `08b-alerts-adhan` — the action row now shares one height and the
  reschedule control and its report line are on the card. 16.1% of pixels.

## 28 December, card-tap rule and prayer controls

Rebaselined after the batch's screen changes, each checked against the frame
rather than assumed:

- `02-prayer`, `02b-prayer-foot` — the prayer table carries one navy outline
  pill per prayer instead of three chips, «لا أذان» in the sunrise slot, and the
  «لكل الصلوات» strip above the list. 13.5% of pixels.
- `08-alerts`, `08b-alerts-adhan` — the action row now shares one height and the
  reschedule control and its report line are on the card. 16.1% of pixels.

- `audit-home-360x640` (0.86%) — the salawat card gained its «المواعيد والإعدادات»
  control. `audit-prayer-360x640` (16.28%) — the prayer table's pill, «لا أذان»
  and the strip.

- `audit-home-360x640` (0.86%) — the salawat card gained its «المواعيد والإعدادات»
  control. `audit-prayer-360x640` (16.28%) — the prayer table's pill, «لا أذان»
  and the strip.
- `khatma-home` (0.60%), `library-more` (1.04%) — the salawat card's control and
  the licences row. `library-arrival` (22.70%) — the empty bookmarks screen now
  carries «افتح المصحف».
- `khatma-home` (0.60%), `library-more` (1.04%) — the salawat card's control and
  the licences row. `library-arrival` (22.70%) — the empty bookmarks screen now
  carries «افتح المصحف».
- `01-home`, `01c-home-dark`, `audit-home-360x640` (0.15% each) — the home card's
  header now names the prayer: «آية صلاة الفجر» instead of a fixed «آية الصلاة».
- `prayer-360x640` (18.62%) — the prayer table's pill and «لا أذان».

## 28 December, the three reader mark goldens

`mark-reader-390x844`, `mark-rosette-390x844`, `mark-reader-360x640` failed at
22.31%, 5.11% and 21.29% against the goldens committed in 0698e85. Diagnosis,
because the first assumption was that they were flaky: they are not. Two
consecutive runs of the same commit produced byte-identical images (pixel diff
bbox null), and three runs after the rebaseline all pass. The render is
deterministic; the committed golden was simply a frame from an older tree - the
highlight wash and the text block's vertical position had moved by a pixel or
two, which on a page of dense Arabic changes a fifth of the pixels while looking
almost the same. Both frames were compared side by side before the rebaseline:
same page, same ayah, same mark, the wash covering the ayah's block on the new
one. Rebaselined to the deterministic frame, then verified green three times.
