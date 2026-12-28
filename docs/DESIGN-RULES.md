# Design rules

Decisions that were made once, with the numbers behind them, so they are not
quietly reversed later by someone who never saw the options.

## Frame harnesses must render a real phone

Every frame harness renders with a real gesture inset and a real status bar.

A harness that renders at zero bottom inset and no status bar produces a picture
of a phone nobody owns, and that picture hid a defect we had already shipped
past four times: a row of actions sitting within ten pixels of the bottom edge,
which on a phone with gesture navigation is under the gesture bar or close
enough that a swipe up starts on it. The frame passed; the device would not.

The rule: if the picture we approve is not the picture he will see, the approval
means nothing.

## The ayah panel's actions are two rows of two

Measured at the panel's own label style, right to left, at 390dp:

| action | label | text width | action width |
| --- | --- | --- | --- |
| الملاحظة | 88.0 | 104.0 |
| تشغيل من هنا | 132.0 | 148.0 |
| مشاركة | 66.0 | 82.0 |
| المزيد | 66.0 | 82.0 |

Sum 416.0 against an action-row width of 374.0 measured off the render tree -
which is the 42 px overflow Flutter reported. One row of four does not fit and
cannot be made to fit without shrinking the type or shortening a label, and both
of those were ruled out: the panel is the densest text on the screen and he
reads it in the masjid.

So the actions are two rows of two, each centred in its half: 187 dp per cell
against a 156 dp widest label, 31 dp of slack in the tightest cell. No
horizontal scrolling, «المزيد» always visible, no divider between the rows -
all four are peers on the same ayah and a hairline would invent a hierarchy that
does not exist.

## The ayah panel is sized to its content

A fixed 72% sheet opened as a wall of empty paper for a short ayah, with the
actions stranded at the bottom - and al-Fatiha is nothing but short ayahs, so
that was the first panel anyone would see. It is now a maximum of 80% of the
screen with the body shrink-wrapping and scrolling beyond that, and its bottom
padding adds `MediaQuery.viewPadding.bottom`.

## The shipping text size, written down so nobody "fixes" it

The reader opens at step 0: 15 sp in the Iqra Naskh face at 1.9 leading, which
is a line pitch of 28.5 dp. The page box on a 390 x 844 dp phone is 300 x 621 dp,
so a page holds about 21 lines in a 300 dp column. The four larger steps are the
reader's own enlargement, not a standard the layout has to meet.

At that step 15 of the 604 pages hold more than their box and the reader reflows
them - the text flows on and continues onto the next page - rather than scrolling
or truncating. If that number grows, a layout change has started pushing text off
a page, and `page_size_test` fails.

No test may hardcode a value a design token owns. A test that duplicates a token
tests its own memory of the product, and it drifts the moment the token moves.

## A short page is the end of a surah, and al-Fatiha is the extreme case

Page 1 carries al-Fatiha alone: seven short ayahs, ending a third of the way down,
with the rest of the page blank. That is not an unfinished page, it is where the
surah ends - and the printed mushaf does the same, which is why the page has been
left as it is rather than filled or centred.

The rule: a page may be short only because the surah ends there. Pages 2 to 604
all start on the same top line, and nothing is vertically centred per page - a
mushaf whose lines move down the page as you turn breaks memorisation, because a
hafiz remembers where a line sits as much as what it says.

## Short pages: pages 1 and 2 only

Measured off a Madinah mushaf scan (archive.org quran-madinah, 622 pages,
515x792 pt, "15 Lines Quran"), as percentages of page height: ornamental border
3.7-17.1%, empty dome 17.1-34.8%, surah-name band 34.8-41.5%, the seven ayah
lines 42.7-82.7%, blank 82.7-84.0%, bottom border 84.0-97.3%. Line pitch is
60.5 px on page 1 against 59.7 on a body page, so the leading there is not more
generous. The block's centre sits at 62.7%, not 50%: the print balances the page
with the ornament above it, not by centring in a blank frame.

So the rule has two halves:

- A page may be short because the surah ends on it.
- Pages 1 and 2 are the only pages whose block does not start on the body grid.
  Their band and block are one group placed in the lower middle of the frame:
  band 35.5%-44.1%, block 44.3%-65.8% on our 736 dp page box, against the print's
  band 34.8%-41.5% and block 42.7%-82.7%. From page 3 onward every page starts
  on the same top line, because a hafiz reads by position and a page that starts
  lower is a different page.

We do not copy the ornament: the placement principle is the print's, the frame
and the decoration are ours. Rendered both ways on 25 Dec 2026 and chosen from
the pixels - the alternative, band at the top with the block centred below it,
left the band 240 dp from the words it names and read as three zones.

Not fixed by this rule: our column holds more words per line than the print's,
so our pages are shorter than the print's are. Measured over all 604 pages at the
reader's 300 x 621 dp content box: mean fill 73.9%, median 70.5%, 489 pages under
80%, 15 over 95%. On the real 736 dp page box that is about 62% mean. The blank
bottom is the whole mushaf, not pages 1 and 2 - if it is to change, it is the
size or the pitch that changes, and that is a decision with its own numbers.

## The test suite

Two rules, learned the hard way on 25 Dec 2026.

**No test may throw at load.** Anything that can fail belongs in setUp or
setUpAll, where it fails as one named test with a message. A throw at the top
level of a file kills the run instead of failing a test, and the failure it
leaves behind is a harness that cannot close its stream - which then takes out
whatever was queued behind it. A test that throws on load is worse than a test
that fails.

**A suite must run alone, in any order, against a store nobody else has
touched.** If a file needs another file to have run first, its result means
nothing in a pool: it passes or fails by scheduling, not by the product. This is
the same rule as the preferences store and the databases - a test that depends
on what another test left behind is not a test.

Tried and eliminated, so nobody spends the evening on it again: giving each test
process its own database directory did not fix the pool death, and it broke nine
files that open the database by path themselves. A deliberately load-throwing
file did not reproduce the death either - the pool kept running through it. So
the cause is still unknown; what is known is that hermeticity is worth having on
its own terms.
