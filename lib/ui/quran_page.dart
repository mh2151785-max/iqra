// Quran: hub, index, reader, tafsir, search, reciters.
import 'dart:async';
import '../core/surah_names_en.dart';

import '../core/app_links.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'reader_chrome.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/audio.dart';
import '../data/bookmarks.dart';
import '../data/content.dart';
import '../data/khatma.dart';
import '../data/notes.dart';
import 'divisions_page.dart';
import 'shell.dart';
import 'hifz_page.dart';
import 'khatma_page.dart';
import 'mushaf_pagination.dart';
import 'player_page.dart';
import 'entries.dart';
import 'widgets.dart';
import 'direction.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route is PageRoute<dynamic>) {
      QuranEntry.routes.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    QuranEntry.routes.unsubscribe(this);
    super.dispose();
  }

  /// A screen pushed over the list was popped back to it: that is an entry,
  /// the second of the two the owner's rule counts.
  @override
  void didPopNext() => QuranEntry.entered();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    // The hub card is a piece of the mushaf, so it wears the paper the owner
    // chose for the mushaf, not the app's surface. On the night paper it is
    // near the app's own dark ground, which is why the card's edge is chosen
    // by IqraPageColors.edgeOn rather than a fixed hairline.
    final IqraPageTone tone = context.pageTone;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[s, AudioService.instance]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(Tr.t('القرآن'), style: t.displaySmall),
                const Spacer(),
                // The frame puts the search beside the title rather than in
                // the tile grid: it is a way into the book, not one of the
                // four things the grid lists.
                // No bookmark here: the Quran tab is for reading, and the
                // owner's words on the shipped app's own bookmark button were
                // «التطبيق القديم يوجد علامة حفظ وهذا خطأ، هو ليس صفحة قرآن
                // لحفظها». Search is the only way in beside the title.
                IconButton(
                  tooltip: Tr.t('البحث'),
                  onPressed: () => _push(context, const SearchPage()),
                  icon: const Icon(Icons.search, size: 24),
                ),
              ],
            ),
            // The frame's card is a piece of the mushaf, not a row about it:
            // the surah on the right, «المصحف» on the left, the page's own
            // words under them, and the page number in a round badge at the
            // foot beside the sentence that opens it.
            _SlideInFromStart(
              child: IqraCard(
              onTap: () => openReader(context),
              color: tone.page,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // The name at the start, «المصحف» at the far end, and the
                  // space between them is what fills the row. It used to sit
                  // left of centre at labelSmall - the owner circled it: «مكانها
                  // غلط وحجمها صغير ... عايزها على أقصى شمال الصف» (30
                  // December). Both are on one baseline, the name at reading
                  // size and «المصحف» a step under it in weight, not in size.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                            surahNameFor(s.lastSurah ?? 1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // The shipped card sets the name at reading size
                            // and ordinary weight; ours set it large and heavy,
                            // which made the card read as a title page.
                            style: t.titleMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: tone.ink)),
                      ),
                      const SizedBox(width: IqraSpace.s2),
                      // «المصحف» is the card's own name for what it is, so it
                      // is set in the page's terracotta, not the app's grey.
                      Text(Tr.t('المصحف'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall?.copyWith(
                              // One colour for the card's rule and the word
                              // that names it: the owner read them as two
                              // shades of the same thing and asked for one
                              // (30 December). Same value the rule draws in.
                              color: _hubInk(Theme.of(context).brightness),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                  // The words' descenders (the ص of «المصحف», the ق of a surah
                  // name) used to reach the rule and read as struck through:
                  // the owner circled exactly that on 29 December. One more
                  // step of air, and the rule sits under the words.
                  const SizedBox(height: IqraSpace.s3),
                  // The rule sits between the header and the page's words, the
                  // way the shipped card has it. It used to sit under the
                  // words, and that one thing was most of why he said the
                  // rebuilt card «لا يشبه التطبيق القديم».
                  const _HubRule(),
                  // Air under the rule: at a large text size the slice's first
                  // line sat against the rule and read as one more rule.
                  const SizedBox(height: IqraSpace.s4),
                  // A slice of the page he stopped on, in the face the page
                  // itself is set in.
                  _PageSlice(
                    page: s.lastPage,
                    surah: s.lastSurah,
                    ayah: s.lastAyah,
                    empty: s.lastSurah == null,
                  ),
                  const SizedBox(height: IqraSpace.s3),
                  Row(
                    children: <Widget>[
                      // The badge is the first thing in the row, which in
                      // Arabic is the right-hand end, and it is a plain thin
                      // ring: the shipped card carries no ornament there.
                      Container(
                        // 44 dp: the shipped card's ring measured 47.5 dp on a
                        // 392 dp card, which is 43.4 dp on ours.
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tone.page,
                          // Deeper than the bare marker: the ring and the
                          // number were the palest things on the card, and the
                          // owner asked for both to carry more weight (30
                          // December). Blending towards the ink deepens the
                          // terracotta on paper and lightens it in the dark,
                          // so it gains contrast in both.
                          // The same token as the rule and «المصحف», in both
                          // themes: blending the ink into the marker gave the
                          // dark card a dark terracotta ring while the word
                          // beside it was the night marker (measured
                          // 162,68,43 against 240,161,132).
                          border: Border.all(
                              color: _hubInk(Theme.of(context).brightness),
                              width: 1.5),
                        ),
                        child: Text(s.n(s.lastPage),
                            style: t.bodyLarge?.copyWith(
                                color: _hubInk(Theme.of(context).brightness),
                                fontWeight: FontWeight.w500)),
                      ),
                      const SizedBox(width: IqraSpace.s3),
                      Expanded(
                        child: Text(
                            Tr.t('تابع من صفحة {n}', <String, String>{
                              'n': s.n(s.lastPage),
                            }),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            // Ordinary weight at reading size, the way the
                            // shipped card says it. Ours was bold and larger.
                            style: t.bodyMedium?.copyWith(
                                color: tone.ink, fontWeight: FontWeight.w400)),
                      ),
                      // The way in, said the way the shipped card says it: a
                      // chevron at the row's far end.
                      chevronForward(context, size: 22, color: tone.marker),
                    ],
                  ),
                ],
              ),
              ),
            ),
            const SizedBox(height: IqraSpace.s3),
            Row(
              children: <Widget>[
                _tile(context, Icons.list_alt, Tr.t('الفهرس'), p.prayerNext,
                    () => _push(context, const IndexPage())),
                const SizedBox(width: IqraSpace.s3),
                _tile(context, Icons.search, Tr.t('البحث'), p.prayerNext,
                    () => _push(context, const SearchPage())),
              ],
            ),
            const SizedBox(height: IqraSpace.s3),
            Row(
              children: <Widget>[
                _tile(context, Icons.bookmark_border, Tr.t('العلامات'), p.prayerNext,
                    () => _push(context, const BookmarksPage())),
                const SizedBox(width: IqraSpace.s3),
                _tile(context, Icons.edit_note, Tr.t('الملاحظات'), p.prayerNext,
                    () => _push(context, const NotesPage())),
              ],
            ),
            const SizedBox(height: IqraSpace.s3),
            Row(
              children: <Widget>[
                _tile(context, Icons.school_outlined, Tr.t('الحفظ'), p.prayerNext,
                    () => _push(context, const HifzPage())),
              ],
            ),
            SectionHeader(Tr.t('التلاوة')),
            IqraCard(
              onTap: () => _push(context, const RecitersPage()),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(IqraRadius.rCard),
                    ),
                    child: Icon(Icons.mic_none, color: p.prayerNext),
                  ),
                  const SizedBox(width: IqraSpace.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(Tr.t('القراء'), style: t.titleLarge),
                        Text(
                          RecitationCatalogue.instance.complete.isEmpty
                              ? Tr.t('جارٍ تحميل القائمة…')
                              : Tr.t('{n} تلاوة كاملة المصحف', <String, String>{
        'n': Settings.instance.n(RecitationCatalogue.instance.complete.length),
      }),
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  chevronForward(context, size: 20),
                ],
              ),
            ),
            if (AudioService.instance.recitation != null) ...<Widget>[
              const SizedBox(height: IqraSpace.s3),
              MiniPlayer(
                onTap: () => _push(context, const PlayerPage()),
                onPickReciter: () => _push(context, const RecitersPage()),
              ),
            ],
            SectionHeader(Tr.t('الختمة')),
            IqraCard(
              onTap: () => _push(context, const KhatmaPage()),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(IqraRadius.rCard),
                    ),
                    child: Icon(Icons.auto_stories_outlined, color: p.accent),
                  ),
                  const SizedBox(width: IqraSpace.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(Tr.t('الختمة'), style: t.titleLarge),
                        Text(
                          !Khatma.instance.hasPlan
                              ? Tr.t('لم تبدأ خطة بعد. ابدأ خطة')
                              : Tr.t('عليك اليوم {n} صفحة · بقي {d}',
                                  <String, String>{
                                    'n': Settings.instance
                                        .n(Khatma.instance.todayRemaining),
                                    'd': dayCountPhrase(
                                        Khatma.instance.daysLeft,
                                        latin: Settings.instance.latinDigits),
                                  }),
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  chevronForward(context, size: 20),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s7),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, Color color,
      VoidCallback? onTap) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: IqraCard(
        onTap: onTap,
        // The frame's tile is 225px at this width; 28dp of inset made it
        // 258, so the inset comes down until the box matches.
        padding: const EdgeInsets.symmetric(
            vertical: 14, horizontal: IqraSpace.s4),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 6),
            Text(label,
                style: t.labelMedium?.copyWith(
                    color: onTap == null ? p.inkTertiary : p.ink)),
            if (onTap == null)
              Text('قريبًا',
                  style: t.labelSmall?.copyWith(color: p.inkTertiary, fontSize: 9)),
          ],
        ),
      ),
    );
  }

  static void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class IndexPage extends StatelessWidget {
  const IndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(
        title: Text(Tr.t('الفهرس')),
        actions: <Widget>[
          IconButton(
            tooltip: Tr.t('الأجزاء والأحزاب'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const DivisionsPage())),
            icon: const Icon(Icons.grid_view_outlined, size: 22),
          ),
        ],
      ),
      body: FutureBuilder<List<Surah>>(
        future: Content.instance.surahs(),
        builder: (context, snap) {
          // No spinner at the top of the list: it sat in the first row under
          // the bar and read as a mark in the app bar itself.
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox.shrink();
          }
          final list = snap.data ?? const <Surah>[];
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.menu_book_outlined,
              title: Tr.t('فهرس المصحف غير متاح'),
              message: Tr.t('لم تُثبَّت بيانات المصحف على هذا الجهاز.'),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: p.hairline),
            itemBuilder: (context, i) {
              final s = list[i];
              return ListTile(
                onTap: () => openReader(context, surah: s.number),
                title: Text(s.displayName, style: t.bodyLarge),
                subtitle: Text(
                    '${Tr.t(s.kindAr)} · ${Tr.t('{n} آية', <String, String>{'n': Settings.instance.n(s.ayahCount)})}',
                    style: t.bodySmall),
                trailing: MushafLayout.instance.ready
                    ? Text(
                        Tr.t('صفحة {n}', <String, String>{
                  'n': Settings.instance.n(
                      MushafLayout.instance.pageOfAyah(s.number, 1)),
                }),
                        style: t.bodySmall)
                    : null,
              );
            },
          );
        },
      ),
    );
  }

}

/// The reader is a full screen: a mushaf page is a fixed rectangle, and a
/// bottom navigation bar under it would take height from the page and reflow
/// the whole mushaf. Every entry point goes through here, on the root
/// navigator, so the page box - and with it the page count - is the same
/// however the reader was opened.
Future<void> openReader(BuildContext context,
    {int? page, int? surah, int? ayah}) {
  final NavigatorState nav = Navigator.of(context, rootNavigator: true);
  final void Function({int? page, int? surah, int? ayah})? jump =
      ReaderPage.jump;
  if (ReaderPage.isOpen && jump != null) {
    // One reader, always. He changes surah from the index the reader itself
    // opened, and pushing a second reader there stacked one route per surah:
    // the back button then walked him through every surah he had looked at
    // instead of out of the reader. So the reader already on the stack is
    // asked to show the new position, and everything above it is closed.
    nav.popUntil((Route<dynamic> r) => r.settings.name == ReaderPage.routeName);
    jump(page: page, surah: surah, ayah: ayah);
    return Future<void>.value();
  }
  return nav.push(MaterialPageRoute<void>(
      settings: const RouteSettings(name: ReaderPage.routeName),
      builder: (_) => ReaderPage(page: page, surah: surah, ayah: ayah)));
}

/// The height the recitation strip takes at the foot of the reader. The page's
/// text stops here; the paper does not.
const double _kReaderStripHeight = 64;

/// The reader's top bar, from the screen's top edge to its foot. The page box
/// is the whole screen and the bar is drawn over it, so the page carries this
/// much at its head while the bars are up or its first line sits under them.
const double kReaderTopBarHeight = 54;

/// Test hook: when set, every page frame prints the fill it measured for its
/// own box. Off in the app; a test turns it on to audit every page of a surah
/// at a given size without a browser in the loop.
bool iqraPrintFill = false;

/// Test hook: when set, every page frame prints what its build cost and how
/// much of it was the page's own layout measurement. Off in the app.
bool iqraPrintFlip = false;

/// How many page frames have been built, and how many of those had to lay the
/// page out. The difference between the two is what a turn should cost.
int iqraPageBuilds = 0;
int iqraPageLayouts = 0;

/// A page's finished layout, shared between page frames and filled ahead of
/// time for the pages either side.
///
/// A page's layout is a function of the page and the box it sits in, and it
/// costs a full text measurement of the page. Paid on the frame the page
/// arrives, that measurement is part of the turn the finger is making - so the
/// pages either side are measured while the reader's page stands still, and a
/// turn then finds the answer already worked out.
/// Whether a page that is turning is drawn from its own exact-size picture.
///
/// A switch rather than a constant so the harness can render the same mid-turn
/// frame both ways and diff them pixel by pixel: the picture ships only if the
/// two frames agree. Turning is the one moment where the page's text does not
/// change between frames, so the text does not need painting again either.
bool iqraTurnRaster = true;

/// How many frames were drawn from a page's picture. The harness reads it to
/// prove the picture path actually ran, rather than passing because the page
/// was drawn live on both sides of the diff.
int iqraRasterFrames = 0;

final Map<String, MushafPageLayout> iqraPageLayoutCache =
    <String, MushafPageLayout>{};

/// Keeps the shared cache to a handful of pages: the ones either side of where
/// he is reading, and a little history for turning back.
void iqraRememberPageLayout(String key, MushafPageLayout layout) {
  iqraPageLayoutCache[key] = layout;
  while (iqraPageLayoutCache.length > 8) {
    iqraPageLayoutCache.remove(iqraPageLayoutCache.keys.first);
  }
}

/// The whole fitting rule for one page, in one place: the print's own leading,
/// then the 8% of leading it may give before the page is allowed to scroll,
/// then the 8% of size it may give, then a short page centred in its paper.
///
/// Returns the layout and the factor the page ended up shrunk by, so the frame
/// that draws it and the prewarm that measured it ahead of time cannot drift
/// apart.
({MushafPageLayout layout, double scale, double face}) iqraFitPage({
  required List<MushafSection> sections,
  required List<MushafSection> Function(TextStyle shrunk) sectionsAt,
  required TextStyle base,
  required double width,
  required double height,
  required TextScaler scaler,
  required ShortPagePlacement place,
  required double pitch,
  required double faceSize,
  bool probe = false,
}) {
  // One way to say "lay this page out at this size": the face, and nothing
  // else. The pitch follows from it (the face times one constant), so there is
  // no second knob that can scale the type and the leading by different
  // amounts. A `scale` parameter used to sit here and multiply both, which is
  // how a page came to be laid out at one size and measured at another.
  MushafPageLayout measureAt(double face, ShortPagePlacement where) {
    final TextStyle at = base.copyWith(fontSize: face);
    return mushafPageLayout(
      sections: sectionsAt(at),
      base: at,
      width: width,
      height: height,
      scaler: scaler,
      placement: where,
      fixedPitch: face * kMushafPitchOverFace,
    );
  }

  // The default step's face is searched, not derived. Three formulas were
  // wrong before this one because they assumed how the layout computes its own
  // height; a search asks the drawing function itself one question - does this
  // page fit its box with a real margin - and cannot disagree with it.
  //
  // It is anchored on the densest page the reader has laid out so far: the
  // cached face only ever comes down, and page 552 (the densest of the 604)
  // is what pulls it to its final value. Cached per box size.
  // The default step's face is measured, never computed. The page is laid out
  // at this face, the frame measures what was actually painted, and
  // _measureRealFit lowers the face for this box until the page clears it with
  // a real margin. Every model of the height - four formulas and a binary
  // search over the layout's own line count - disagreed with the painted page
  // (the search said page 552 was 13 lines at 15.27 where it painted 18 lines
  // and 608 dp in a 538 box), so the only number left is the one on screen.
  double face = faceSize;
  if (Settings.instance.mushafStep == 0) {
    final String key =
        '${width.toStringAsFixed(1)}x${height.toStringAsFixed(1)}';
    // A face measured on a previous launch for this same box: the very first
    // frame is then already the right size.
    if (iqraFaceBest[key] == null &&
        Settings.instance.mushafFaceBox == key &&
        Settings.instance.mushafFaceSize != null) {
      iqraFaceBest[key] = Settings.instance.mushafFaceSize!;
    }
    final double? best = iqraFaceBest[key];
    final double? known = iqraDefaultFaceCache[key];
    // The probe tries the face it is testing; every other page draws the
    // largest face known to fit, so what is on screen never overflows.
    final double? want = probe ? known : (best ?? known);
    if (want != null && want < face) face = want;
  }
  MushafPageLayout built = measureAt(face, place);
  if (!built.overflow && built.fill < 0.9) {
    built = measureAt(face, ShortPagePlacement.centreAll);
  }
  return (layout: built, scale: 1.0, face: face);
}

/// The printed page's own side margin, as a share of the screen's width. The
/// owner measured it on the video: the text runs from x=23 to x=517 of a 540 px
/// frame, so 4.2% a side - the paper itself is edge to edge.
const double _kPageSideMarginShare = 0.042;
/// The longest line of the 604 pages of the print, in px, and the size it was
/// measured at. Every other line in the book is shorter, so the face that makes
/// this one fill the column exactly is the face at which nothing wraps.
const double kPrintWidestLinePx = 576.5;
const double kPrintWidestLineRef = 20;

/// The print's leading over its face, measured on its own page: 2.58.
const double kPrintPitchOverGlyph = 2.58;
/// The face the densest page of the mushaf fits at, and the box it was
/// measured in, so the default can be computed for this device's own box.
const double kMushafFitFace = 18.7;

/// The default face each box has been found to fit at, keyed by the box. It
/// only ever comes down: a denser page that needs a smaller face lowers it for
/// every page after it. Cleared when the box changes, because it is keyed by it.
final Map<String, double> iqraFaceLo = <String, double>{};
/// The largest face known to fit each box. The visible page draws this, never
/// one that overflows: growth on a first frame reads as the page settling,
/// shrinkage reads as a bug.
final Map<String, double> iqraFaceBest = <String, double>{};
final Map<String, double> iqraFaceHi = <String, double>{};
final Map<String, double> iqraDefaultFaceCache = <String, double>{};
const double kMushafFitBox = 730;
const double kMushafFitMargin = 10;

/// The leading the mushaf is set at, as a multiple of the face: the ratio the
/// version the owner remembers as correct had (21.49 face, 45.63 pitch).
const double kMushafPitchOverFace = 2.123;

/// The smallest page box the reader can draw a page in: the card margins and
/// the page's own padding come off the box before any text is laid out.
bool _boxTooSmall(BoxConstraints box) =>
    box.maxWidth * (1 - 2 * _kPageSideMarginShare) <= 0 ||
    (box.maxHeight - 2 * IqraSpace.s5) <= 0;

/// Shown instead of the page when the box cannot hold one. It names the cause
/// and offers the cure, because a reader whose system font is too large cannot
/// act on a description of the problem.
class _PageBoxTooSmall extends StatelessWidget {
  const _PageBoxTooSmall({required this.onOpenDisplaySettings});
  final Future<void> Function() onOpenDisplaySettings;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(IqraSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.text_fields, size: 28, color: p.inkTertiary),
            const SizedBox(height: IqraSpace.s4),
            Text(
              Tr.t('حجم خطّ الجهاز كبير جدًا على صفحة المصحف، فلا يبقى لها موضع. '
                  'صغّر حجم الخط من إعدادات العرض ثم عُد إلى هنا.'),
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(height: 1.7),
            ),
            const SizedBox(height: IqraSpace.s4),
            OutlinedButton(
              onPressed: onOpenDisplaySettings,
              child: Text(Tr.t('إعدادات العرض')),
            ),
          ],
        ),
      ),
    );
  }
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, this.page, this.surah, this.ayah});

  /// The reader's route name, so the recitation path can find the page that is
  /// already open instead of stacking a second one on top of it.
  static const String routeName = 'reader';

  /// Whether a reader is on the stack. One is enough: a second copy would show
  /// the same page twice and leave two back presses to get out.
  static bool isOpen = false;

  /// The open reader's own way of showing another position. [openReader] calls
  /// this instead of pushing a second reader, so changing surah replaces the
  /// page under the reader rather than stacking a route he then has to press
  /// back through. Null when no reader is mounted.
  static void Function({int? page, int? surah, int? ayah})? jump;
  /// A computed page number, when the caller already has one.
  final int? page;

  /// Otherwise the reader opens at the page that holds this position.
  final int? surah;
  final int? ayah;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  /// The box the page's words are given, reported by the page itself, so the
  /// default face is measured offstage at exactly it and never predicted.
  double _boxW = 0;
  double _boxH = 0;

  void _noteBox(double w, double h) {
    if ((w - _boxW).abs() < 0.01 && (h - _boxH).abs() < 0.01) return;
    _boxW = w;
    _boxH = h;
    _rebuildSoon();
  }

  /// The page number is computed from the content, so it does not exist until
  /// the mushaf has been laid out for this phone's page box.
  int _page = 1;
  bool _ready = false;
  bool _laying = false;
  /// The ayahs of the page on screen, kept for the app bar's bookmark state.
  List<Ayah> _ayahs = const [];

  /// The ayah the reader arrived for, lit for a few seconds so "jump to my
  /// bookmark" lands on something the eye can find on a full page.
  int? _arrivalSurah;
  int? _arrivalAyah;
  Timer? _arrivalTimer;

  /// The ayah the recitation is on right now, and the page that holds it.
  int? _audioSurah;
  int? _audioAyah;
  int? _audioPage;

  /// Following means the page turns itself to keep the reciting ayah in front
  /// of the reader. Turning a page by hand stops it; the pill brings it back.
  bool _following = true;

  /// The pager. One page on screen; the hand turns it left and right, which is
  /// how a mushaf is read. RTL, so the next page comes from the left.
  late PageController _controller;

  /// True while the app is the one turning the page, so a programmatic turn is
  /// not mistaken for the reader turning it by hand.
  bool _programmatic = false;

  /// True when the page on screen is taller than its frame at the current size
  /// and therefore scrolls. Marked next to the page number, and only there.
  bool _pageScrolls = false;

  /// True while the pager or the page under it is moving, so the bars do not
  /// disappear mid-scroll.
  bool _pageScrolling = false;

  /// The scroll position of the page on screen, so the ⇅ control can move it.
  ScrollController? _pageScrollController;

  /// One screenful down the page, and back to the top from the foot.
  void _scrollPageDown() {
    final ScrollController? c = _pageScrollController;
    if (c == null || !c.hasClients) return;
    final ScrollPosition pos = c.position;
    final double step = pos.viewportDimension * 0.9;
    final bool atFoot = pos.pixels >= pos.maxScrollExtent - 1;
    final double target =
        atFoot ? 0 : math.min(pos.pixels + step, pos.maxScrollExtent);
    c.animateTo(target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic);
  }

  /// Which page holds which ayah, filled from every page frame that loads.
  /// Following the recitation reads this first, so an ayah already on a loaded
  /// page costs no database query at all - which matters once the highlight
  /// moves every few seconds.
  final Map<String, int> _pageOfAyah = <String, int>{};


  /// The tear-off [openReader] calls, held in a field so dispose can tell
  /// whether the hook on the class is still this reader's.
  late final void Function({int? page, int? surah, int? ayah}) _jumpHandler =
      _jumpTo;

  /// A position asked for before the reader had its pages. Served at the end of
  /// the first layout.
  ({int? page, int? surah, int? ayah})? _pendingJump;

  /// Shows another position in this reader, without leaving it. The reader is
  /// one screen by design: changing surah is a change of page, not a new screen
  /// to come back from.
  void _jumpTo({int? page, int? surah, int? ayah}) {
    if (!_ready) {
      // The index can be reached before the mushaf index has loaded - the
      // reader is still opening. Keep the request and serve it when the pages
      // exist, rather than dropping the surah he chose.
      _pendingJump = (page: page, surah: surah, ayah: ayah);
      return;
    }
    final int wanted = page ??
        MushafLayout.instance.pageOfAyah(
          surah ?? Settings.instance.lastSurah ?? 1,
          ayah ?? 1,
        );
    final int target = wanted.clamp(1, MushafLayout.instance.count);
    _arrivalTimer?.cancel();
    setState(() {
      if (surah != null && ayah != null) {
        _arrivalSurah = surah;
        _arrivalAyah = ayah;
      } else {
        _arrivalSurah = null;
        _arrivalAyah = null;
      }
    });
    if (_arrivalAyah != null) {
      _arrivalTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) {
          setState(() {
            _arrivalSurah = null;
            _arrivalAyah = null;
          });
        }
      });
    }
    _goTo(target, follow: false);
  }

  @override
  void initState() {
    super.initState();
    ReaderPage.isOpen = true;
    ReaderPage.jump = _jumpHandler;
    _page = widget.page ?? 1;
    Notes.instance.addListener(_onNotes);
    AudioService.instance.addListener(_onAudio);
    AudioService.instance.followRequest.addListener(_onFollowRequest);
  }

  void _onNotes() {
    if (mounted) setState(() {});
  }

  /// Hides or shows the system's own bars with the reader's.
  void _setImmersive(bool immersive) {
    SystemChrome.setEnabledSystemUIMode(
      immersive ? SystemUiMode.immersiveSticky : SystemUiMode.manual,
      overlays: immersive
          ? const <SystemUiOverlay>[]
          : SystemUiOverlay.values,
    );
  }

  @override
  void dispose() {
    // The system bars always come back: a reader left immersive would take the
    // status bar away from every screen after it.
    _setImmersive(false);
    // The recitation does not belong to this screen any more: it keeps playing
    // when he leaves the reader, and the notification carries the stop. It
    // used to be stopped here on the reasoning that a recitation he could not
    // see was one he had to hunt for - and the owner's answer, on 31 December,
    // is that a recitation which dies when he leaves the page is worse: he
    // wants it to continue while he reads elsewhere or the screen is off.
    ReaderPage.isOpen = false;
    if (identical(ReaderPage.jump, _jumpHandler)) ReaderPage.jump = null;
    _arrivalTimer?.cancel();
    Notes.instance.removeListener(_onNotes);
    AudioService.instance.removeListener(_onAudio);
    AudioService.instance.followRequest.removeListener(_onFollowRequest);
    if (_ready) _controller.dispose();
    super.dispose();
  }

  /// Called on every change of the player. The ayah index itself is computed in
  /// AudioService from the real timing windows; this only maps it to a page and
  /// decides whether the page should follow it.
  /// Where the lines of the page on screen end, in global coordinates. The
  /// chrome's opaque edge is moved to the next of these below the bar, so a
  /// line is either fully visible or fully hidden.
  List<Rect> _lineBoxes = const <Rect>[];


  /// Where the page box ends, measured from the screen's bottom edge.
  ///
  /// The reader reserves this much under the page in both bar states, so the
  /// strip the recitation banner occupies never sits on a line. A control that
  /// floats at the page's foot has to be placed against the same number, and
  /// the chrome's foreground layer measures from the screen, not from the page.
  double _pageFootInset(BuildContext context) =>
      math.max(70.0, MediaQuery.viewPaddingOf(context).bottom);

  /// The room the top bar takes inside the page's own frame, measured from the
  /// bar rather than assumed from a constant.
  ///
  /// The page frame starts below the device's safe area (see the Column's own
  /// Padding), so what the page has to clear is the bar's measured bottom minus
  /// that inset, plus one step of air. It is the same number whether the bars
  /// are on screen or away: a page that is composed inside the band the bars
  /// occupy can never be covered by them, and a box that does not change with
  /// the bars cannot re-fit the page and jump when they slide in.
  double _pageHeadInset(BuildContext context) {
    // The bar's height already includes the device's safe area: an AppBar pads
    // itself with it. Before the first measurement the constant is the floor.
    final double barHeight = _topBarBottom > 0 ? _topBarBottom : kReaderTopBarHeight;
    return math.max(kReaderTopBarHeight, barHeight) + IqraSpace.s2;
  }

  /// How far the top bar's opaque backing reaches past the bar to land in a gap
  /// between two lines. Zero when the page's lines are not known yet: a bar
  /// that stops at its own edge for one frame is better than a bar that jumps.
  double _topBacking(BuildContext context, double toolbarH) {
    if (_lineEdges.isEmpty) return 0;
    final double barBottom =
        _topBarBottom > 0 ? _topBarBottom : MediaQuery.paddingOf(context).top + toolbarH;
    for (final double e in _lineEdges) {
      if (e > barBottom) return e - barBottom;
    }
    return 0;
  }

  /// Measures the top bar once per frame it changes. Cheap, and it is the only
  /// way to know where the bar really ends: its height follows the title and
  /// the meta line, which wrap.
  /// Measures the foot strip once per frame it changes, for the same reason
  /// the top bar is measured: its height follows its content.
  void _measureBottomBar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final RenderObject? ro = _bottomBarKey.currentContext?.findRenderObject();
      if (ro is! RenderBox) return;
      final double h = ro.size.height;
      if ((h - _bottomBarHeight).abs() < 0.01) return;
      _rebuildSoon(() => _bottomBarHeight = h);
    });
  }

  /// One rebuild per frame, however many measurements report in it.
  ///
  /// A page turn used to fire four or five setStates - the page changed, the
  /// incoming page's ayahs arrived, its line edges, its box, its overflow - and
  /// every one of them rebuilt the whole reader: the three live page frames and
  /// the offstage probe each time. They land in a single frame now, so a turn
  /// rebuilds the page frames once.
  bool _rebuildQueued = false;

  void _rebuildSoon([VoidCallback? change]) {
    change?.call();
    if (_rebuildQueued) return;
    _rebuildQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rebuildQueued = false;
      if (mounted) setState(() {});
    });
  }

  /// The room the foot strip takes inside the page's frame: its measured
  /// height plus one step of air, and never less than the floor the reader has
  /// always kept there.
  double _pageFootStrip(BuildContext context) {
    final double measured = _bottomBarHeight > 0 ? _bottomBarHeight : 0;
    return math.max(_pageFootInset(context), measured + IqraSpace.s2);
  }

  void _measureTopBar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final RenderObject? ro = _topBarKey.currentContext?.findRenderObject();
      if (ro is! RenderBox) return;
      // The bar's own height, not where it currently is: the bars slide in and
      // out, and a global position follows the slide. A height does not, so the
      // page's box is the same number whether the bars are up or away.
      final double bottom = ro.size.height;
      if ((bottom - _topBarBottom).abs() < 0.01) return;
      _rebuildSoon(() => _topBarBottom = bottom);
    });
  }

  /// Where the lines of the page on screen end, in global coordinates. The
  /// chrome's opaque edge is moved to the next of these below the bar, so a
  /// line is either fully visible or fully hidden.
  List<double> _lineEdges = const <double>[];

  /// Where the top bar really ends, measured once per frame it changes: its
  /// height follows the title and the meta line, which wrap.
  double _topBarBottom = 0;

  /// Whether the bars are on screen. The page starts under the top bar while
  /// they are: a page drawn from the very top of the screen puts the surah's
  /// own head behind the bar, and the head came out cut (owner, 29 December).
  /// With the bars away the page takes the whole screen.
  bool _barsVisible = false;

  final GlobalKey _topBarKey = GlobalKey();

  /// The strip at the foot of the reader, measured rather than assumed: the
  /// bar's own height changes with what it carries (a reciter row, a player
  /// row with a progress line, a second line for the time), and a constant
  /// under it is a constant that covers the page's last line.
  final GlobalKey _bottomBarKey = GlobalKey();
  double _bottomBarHeight = 0;
  final GlobalKey<ReaderChromeState> _chromeKey = GlobalKey<ReaderChromeState>();

  void _onLineEdges(int page, List<double> edges) {
    if (!mounted || page != _page) return;
    if (edges.length == _lineEdges.length &&
        (edges.isEmpty || edges.last == _lineEdges.last)) {
      return;
    }
    _rebuildSoon(() => _lineEdges = edges);
  }

  /// The recitation flow chose a surah. Following is turned back on and the
  /// page moves to the surah's first ayah before the timings even resolve, so
  /// the reader is looking at the right page when the voice starts.
  void _onFollowRequest() {
    final int? surah = AudioService.instance.followRequest.value;
    if (surah == null || !mounted) return;
    AudioService.instance.followRequest.value = null;
    setState(() => _following = true);
    // The bars come up with the jump, so the player that is now playing is on
    // screen. One tap puts them away again; the pill is the way back to the
    // reciting page, and it sits above the tap layer so it never toggles them.
    _chromeKey.currentState?.show();
    _jumpTo(surah: surah, ayah: 1);
  }

  void _onAudio() {
    final AudioService a = AudioService.instance;
    final int? surah = a.surah;
    final int? ayah = a.currentAyah;
    // The reader follows the recitation only while the player is actually
    // playing. Stopping the recitation used to leave the last position behind
    // and it kept dragging the page back: the player reports position zero when
    // it stops, the index computation reads that as the surah's first ayah, and
    // the page was moved to it again - so picking another surah after a stop
    // landed on the recitation's page instead of the one he asked for.
    if (surah == null || ayah == null || !a.hasHighlight) {
      if (_audioAyah != null && mounted) {
        setState(() {
          _audioSurah = null;
          _audioAyah = null;
          _audioPage = null;
        });
      }
      return;
    }
    // A pause is not a stop (owner's ruling, 30 December): the ayah he stopped
    // on stays lit, and only a real stop - the player cleared, which nulls the
    // surah above - or leaving the page takes the highlight away. It was
    // cleared on any !isPlaying, so pausing blanked the page.
    if (!a.isPlaying) {
      if (_audioAyah != null) return;
      if (!mounted) return;
      setState(() {
        _audioSurah = surah;
        _audioAyah = ayah;
      });
      return;
    }
    if (surah == _audioSurah && ayah == _audioAyah) return;
    _trackAyah(surah, ayah);
  }

  Future<void> _trackAyah(int surah, int ayah) async {
    final int? known = _pageOfAyah['$surah:$ayah'];
    int? page = known;
    if (page == null) {
      final int computed = MushafLayout.instance.pageOfAyah(surah, ayah);
      page = computed;
      _pageOfAyah['$surah:$ayah'] = page;
    }
    if (!mounted) return;
    final bool moved = page != _audioPage;
    final bool turning = moved && _following && page != _page;
    if (turning) {
      // The next ayah is on another page, so the reader is about to turn to it.
      // The old page stays on screen for the length of that turn, and it must
      // keep its band for all of it: clearing it first is the highlight
      // vanishing and then the page moving - a flicker the reader sees at
      // every page boundary. So the new ayah is held until the turn lands, and
      // the band moves with the page instead of before it.
      _heldSurah = surah;
      _heldAyah = ayah;
      _heldPage = page;
      _goTo(page, follow: true);
      return;
    }
    setState(() {
      _audioSurah = surah;
      _audioAyah = ayah;
      _audioPage = page;
    });
    // The verse the recitation is on is the verse he stopped at, so it is what
    // the next open resumes to and what the home card names.
    _savePosition(page);
    if (moved && _following && page != _page) _goTo(page, follow: true);
  }

  /// What the pill says. The page number alone was read as the reader's own
  /// page: he stood on page fifty-eight, the recitation was on the second page
  /// of the Opening, and «متابعة التلاوة · صفحة ٢» looked like the app had
  /// forgotten where he was. The number is the recitation's page, so the pill
  /// names the verse it is on as well - surah, then ayah, then page - and the
  /// page can only mean one thing. His word on it, 29 December: «موافق على
  /// الصياغة».
  String _recitationLabel() {
    final String page = Settings.instance.n(_audioPage!);
    final int? surah = _audioSurah;
    final int? ayah = _audioAyah;
    if (surah == null || ayah == null) {
      return Tr.t('متابعة التلاوة · صفحة {n}', <String, String>{'n': page});
    }
    return Tr.t('متابعة التلاوة · {s} {a} · صفحة {p}', <String, String>{
      's': surahNameFor(surah),
      'a': Settings.instance.n(ayah),
      'p': page,
    });
  }

  /// The ayah the player moved to while the page was turning, applied as soon
  /// as the page it belongs to is the page on screen.
  int? _heldSurah;
  int? _heldAyah;
  int? _heldPage;

  void _applyHeldAyah() {
    final int? surah = _heldSurah;
    final int? ayah = _heldAyah;
    final int? page = _heldPage;
    if (surah == null || ayah == null) return;
    if (page != null && page != _page) return;
    _heldSurah = null;
    _heldAyah = null;
    _heldPage = null;
    if (!mounted) return;
    setState(() {
      _audioSurah = surah;
      _audioAyah = ayah;
      _audioPage = page;
    });
  }

  /// Opens at the page that holds the position asked for: an explicit page,
  /// else a surah and ayah, else the stored reading position. The page numbers
  /// are the printed mushaf's, so nothing is laid out or recomputed here - the
  /// index is a lookup in the database and page one costs page one's work.
  Future<void> _layOut(BoxConstraints box) async {
    if (_ready) return;
    final double width = box.maxWidth * (1 - 2 * _kPageSideMarginShare);
    final double height = box.maxHeight - 2 * IqraSpace.s5;
    // The builder renders the "box too small" state for this, so returning here
    // is a no-op rather than the first step of a loop.
    if (width <= 0 || height <= 0) return;
    try {
      await MushafLayout.instance.load();
    } catch (_) {
      // The page widget shows its own error state if the index is missing.
    }
    // The print's division loads beside the page rather than in front of it:
    // a page that has it is drawn from it, and one that does not yet is wrapped
    // and redrawn when it arrives. Awaiting it here held the whole reader
    // behind a 1.6 MB asset on every cold open.
    if (!mounted) return;
    // A recitation that is running is where he is, so the reader opens on the
    // verse it has reached rather than on wherever the stored position was
    // when he left. The ayah is lit like an arrival, because it is one.
    final AudioService audio = AudioService.instance;
    // Ayah 0 is the basmala window the timing maps carry before ayah 1, not a
    // verse. Treated as one it sent the reader to the surah's FIRST page and
    // then saved that page over the stored position.
    final int liveAyahNo = audio.isPlaying ? (audio.currentAyah ?? 0) : 0;
    final int? liveAyah = liveAyahNo > 0 ? liveAyahNo : null;
    final int? liveSurah = liveAyah != null ? audio.surah : null;
    final int wanted = widget.page ??
        MushafLayout.instance.pageOfAyah(
          widget.surah ?? liveSurah ?? Settings.instance.lastSurah ?? 1,
          widget.ayah ?? liveAyah ?? Settings.instance.lastAyah ?? 1,
        );
    final int page = wanted.clamp(1, MushafLayout.instance.count);
    // The header names the surah and its revelation place from the cache the
    // app fills at startup. A reader opened before that cache is warm - a cold
    // start, a deep link, a harness - used to list the juz' and the page and
    // drop the designation, then grow it a frame later: a two-fact paint and a
    // flash. The names are fetched here, inside the load the reader is doing
    // anyway, so the header paints once with all four facts.
    if (_surahRows.isEmpty) {
      try {
        await cacheSurahNames();
      } catch (_) {
        // No names is a header with the juz' and the page, not a broken reader.
      }
      if (!mounted) return;
    }
    // A page opened without a verse named - the Quran tab, a plain open - still
    // resumes where he stopped: the stored position is the ayah the page is lit
    // on, not the page's first ayah. It was the first ayah every time, because
    // nothing read the stored one back (owner, 30 December: «بترجع لأول آية في
    // الصفحة»).
    bool litFromStore = false;
    setState(() {
      _page = page;
      _controller = PageController(initialPage: page - 1);
      _ready = true;
      // Arriving at a position (bookmark, note, search hit) marks that ayah, so
      // the page does not just look like any page.
      if (widget.ayah != null) {
        _arrivalSurah = widget.surah;
        _arrivalAyah = widget.ayah;
      } else if (liveSurah != null && liveAyah != null) {
        _arrivalSurah = liveSurah;
        _arrivalAyah = liveAyah;
        litFromStore = true;
      } else {
        final int? keptSurah = Settings.instance.lastSurah;
        final int? keptAyah = Settings.instance.lastAyah;
        if (keptSurah != null &&
            keptAyah != null &&
            MushafLayout.instance.ready &&
            MushafLayout.instance.pageOfAyah(keptSurah, keptAyah) == page) {
          _arrivalSurah = keptSurah;
          _arrivalAyah = keptAyah;
          litFromStore = true;
        }
      }
    });
    // The page the reader opened on is the reading position: opening at 100
    // and closing left the app remembering wherever it had been before.
    _notePosition(page);
    // A flash marks a jump he asked for. The verse he stopped at is where he
    // is reading, so it stays lit instead of going out after six seconds.
    if (_arrivalAyah != null && !litFromStore) {
      _arrivalTimer?.cancel();
      _arrivalTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) {
          setState(() {
            _arrivalSurah = null;
            _arrivalAyah = null;
          });
        }
      });
    }
    final ({int? page, int? surah, int? ayah})? pending = _pendingJump;
    if (pending != null) {
      _pendingJump = null;
      // After the frame that builds the pager: the controller has no clients
      // until the PageView exists, and a jump asked for before that asserts.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _jumpTo(page: pending.page, surah: pending.surah, ayah: pending.ayah);
        }
      });
    }
  }

  /// The reader's own place in the book, saved for the card that continues it.
  ///
  /// It used to be written from one branch of the frame load, under a condition
  /// that was false whenever the recitation was following - and the frame load
  /// only ever ran for a page the pager built ahead. The result was that the
  /// Quran tab's card kept whatever it had been given once and never moved: the
  /// owner read «سورة البينة · تابع من صفحة ٥٩٩» on every open, in his words on
  /// 27 December: «ديه دايما ثابته علي صفحه ٥٩٩ وده غلط». One place saves it
  /// now, and every way of arriving at a page calls it: a hand turn, a jump, a
  /// frame landing, and the recitation turning the page.
  void _notePosition(int page) => _savePosition(page);

  /// Saves where the reader actually is, ayah and all.
  ///
  /// This used to write the page's FIRST ayah every time, so the verse inside
  /// the page was thrown away on every page load: he stopped at the fifth ayah
  /// of a page, left, came back, and the highlight was on the first one, and
  /// the home card kept reading «توقفت عند الآية ١» no matter how far he read
  /// (owner, 30 December). The order here is the reader's own: the ayah the
  /// recitation is on when it is on this page, else the ayah already stored for
  /// this page, and only then the top of the page.
  void _savePosition(int page) {
    int? surah;
    int? ayah;
    if (_audioSurah != null && _audioAyah != null && _audioAyah! > 0 &&
        _pageOfAyah['$_audioSurah:$_audioAyah'] == page) {
      surah = _audioSurah;
      ayah = _audioAyah;
    }
    if (surah == null || ayah == null) {
      final int? keptSurah = Settings.instance.lastSurah;
      final int? keptAyah = Settings.instance.lastAyah;
      if (keptSurah != null && keptAyah != null) {
        final int? keptPage = _pageOfAyah['$keptSurah:$keptAyah'] ??
            (MushafLayout.instance.ready
                ? MushafLayout.instance.pageOfAyah(keptSurah, keptAyah)
                : null);
        if (keptPage == page) {
          surah = keptSurah;
          ayah = keptAyah;
        }
      }
    }
    if ((surah == null || ayah == null) && MushafLayout.instance.ready) {
      final List<Ayah> here = MushafLayout.instance.ayahsOfPage(page);
      if (here.isNotEmpty) {
        surah = here.first.surah;
        ayah = here.first.ayah;
      }
    }
    final int kept = ayah ?? Settings.instance.lastAyah ?? 1;
    unawaited(Settings.instance.setReadingPosition(
        page, surah ?? Settings.instance.lastSurah ?? 1, kept < 1 ? 1 : kept));
  }

  /// The hand turned the page. That is the reader taking the page back from the
  /// recitation, so following stops and the pill offers the way back.
  void _onPageChanged(int index) {
    final Stopwatch? turnWatch = iqraPrintFlip ? (Stopwatch()..start()) : null;
    final int page = index + 1;
    // A page he actually turned counts toward the khatma, with no arithmetic
    // asked of him. Pages he merely opens the app on are not counted.
    if (!_programmatic) Khatma.instance.recordPage(page);
    _notePosition(page);
    setState(() {
      _page = page;
      if (!_programmatic) _following = false;
      // The header reads _ayahs, and _ayahs only arrived with the frame load.
      // The pager builds the page it is scrolling to BEFORE the turn lands, so
      // that load came back while _page was still the old page and was dropped
      // - and nothing asked again. The header then kept the surah he turned
      // from while the page number and the text had already moved: «المؤمنون»
      // over An-Nur on page 352. The layout already knows this page's ayahs, so
      // the title moves with the turn and the frame load only enriches it.
      if (MushafLayout.instance.ready) {
        final List<Ayah> here = MushafLayout.instance.ayahsOfPage(page);
        if (here.isNotEmpty) _ayahs = here;
      }
    });
    if (turnWatch != null) {
      // ignore: avoid_print
      print('iqra_TURN page=$page ms=${(turnWatch.elapsedMicroseconds / 1000).toStringAsFixed(1)}');
    }
    // The turn has landed: the page that holds the ayah the player moved to is
    // the page on screen, so its band can be painted now.
    _applyHeldAyah();
  }

  void _onFrameLoaded(int page, List<Ayah> ayahs) {
    for (final Ayah a in ayahs) {
      _pageOfAyah['${a.surah}:${a.ayah}'] = page;
    }
    if (!mounted || page != _page) return;
    // The page's own ayahs are what the header names, so this one is not
    // deferred: the bar must name the surah of the page on screen in the same
    // frame the page arrives.
    setState(() => _ayahs = ayahs);
    // A page the recitation turned to is not the reader's own reading
    // position; a page the reader is on is.
    if (!_following && ayahs.isNotEmpty) {
      _savePosition(page);
    }
  }

  void _turnBy(int delta) {
    final int next = _page + delta;
    if (next < 1 || next > MushafLayout.instance.count) return;
    if (_following) setState(() => _following = false);
    _goTo(next, follow: false);
  }

  void _goTo(int page, {required bool follow}) {
    if (!_ready || page == _page || page < 1 || page > MushafLayout.instance.count) return;
    final int distance = (page - _page).abs();
    setState(() => _page = page);
    _programmatic = true;
    if (!_controller.hasClients) {
      _programmatic = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goTo(page, follow: follow);
      });
      return;
    }
    if (distance > 2) {
      // A surah change is a jump, not a flip: animating it scrolled through
      // every page in between - building each one on the way - and the page
      // number on the app bar ended up wherever the animation was cut short.
      _controller.jumpToPage(page - 1);
      _programmatic = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyHeldAyah();
      });
      return;
    }
    _controller
        .animateToPage(page - 1,
            duration: const Duration(milliseconds: 240), curve: IqraEasing.standard)
        .whenComplete(() => _programmatic = false);
  }

  Future<void> _toggleBookmark(BuildContext context) async {
    final first = _ayahs.first;
    final existing = Bookmarks.instance.at(first.surah, first.ayah);
    if (existing != null) {
      await Bookmarks.instance.remove(existing.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(Tr.t('حُذفت العلامة'))),
        );
      }
      return;
    }
    // Just the surah name: the list's meta line already carries the ayah and
    // the page, so a generated title repeating them reads as a duplicate.
    final suggestion = _names[first.surah] ?? '';
    final controller = TextEditingController(text: suggestion);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Tr.t('اسم العلامة')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: Tr.t('اسم العلامة')),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (name == null) return;
    await Bookmarks.instance.add(
      surah: first.surah,
      ayah: first.ayah,
      page: _page,
      name: name.isEmpty ? suggestion : name,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Tr.t('حُفظت العلامة'))),
      );
    }
  }

  /// The header's two lines: where in the book the reader is.
  ///
  /// The first line names the surah, or both when a page straddles two. The
  /// second lists the juz' the page carries, the revelation place and the
  /// page. Nothing is picked when a page carries two of something: page 42
  /// holds the tail of 2:252, which closes juz' 2, and 2:253, which opens
  /// juz' 3, so the bar lists both rather than choosing one and being quietly
  /// wrong. The designation is dropped when two surahs share the page, because
  /// one word would then be false for the other.
  ({String title, String meta}) _headerLines(Settings s) {
    if (_ayahs.isEmpty) return (title: 'المصحف', meta: '');
    final List<int> surahs = <int>[];
    final List<int> juzs = <int>[];
    for (final Ayah a in _ayahs) {
      if (!surahs.contains(a.surah)) surahs.add(a.surah);
      if (!juzs.contains(a.juz)) juzs.add(a.juz);
    }
    juzs.sort();
    final String title = surahs
        // Bare, not the print's spelling: the page keeps the mushaf's own
        // tashkeel inside the band and in the ayah text, app chrome is bare.
        // The compact player already says «البقرة», and two spellings of the
        // same name on one screen is the inconsistency he keeps catching.
        //
        // English when English is chosen (owner, 30 December): the page itself
        // stays the mushaf's Arabic, but the bar above it is chrome, and a bar
        // reading «البقرة» over an English interface is the same defect as the
        // hub card and the player line. The mushaf's own header, inside the
        // page, keeps the Arabic through [_surahNameOf].
        .map((int n) => Tr.isEnglish
            ? surahNameFor(n)
            : (_surahRows[n]?.name ?? _names[n] ?? ''))
        .where((String n) => n.isNotEmpty)
        .join(' · ');
    final List<String> parts = <String>[
      if (juzs.isNotEmpty)
              Tr.t('الجزء {j}', <String, String>{
          // Arabic-Indic always inside the mushaf: the reader's own page
          // numbers are the print's, and a Latin page number under an
          // Arabic-Indic ayah number is the two-scripts-one-screen defect he
          // named in the list (item 45).
          'j': juzs.map((int j) => ar('$j', latin: false)).join('\u200E–\u200E'),
        }),
      if (surahs.length == 1)
        if (_surahRows[surahs.first] != null)
          _surahRows[surahs.first]!.meccan ? Tr.t('مكية') : Tr.t('مدنية'),
      Tr.t('صفحة {n}', <String, String>{'n': ar('$_page', latin: false)}),
    ];
    return (title: title, meta: parts.join(' · '));
  }

  @override
  Widget build(BuildContext context) {
    // Both bars are measured from their own boxes every frame; each one only
    // reports when its height really changed, so this settles in a frame and
    // never re-arms itself.
    _measureTopBar();
    _measureBottomBar();
    final s = Settings.instance;
    final ({String title, String meta}) head =
        _ready ? _headerLines(s) : (title: 'المصحف', meta: '');
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextTheme tt = Theme.of(context).textTheme;
    // The bar sits on the mushaf's own paper, so it draws in the page's ink,
    // not the app theme's: in the dark theme the icons and the surah name came
    // out at 233,235,244 on 251,250,246 paper - a contrast of about 1:1
    // (owner's measurement on the shipped screenshot, 30 December).
    final Color barInk = context.pageTone.ink;
    final TextStyle titleStyle = (tt.titleLarge ?? const TextStyle())
        .copyWith(height: 1.2, color: barInk);
    final TextStyle metaStyle = (tt.bodySmall ?? const TextStyle()).copyWith(
        height: 1.3,
        // Also the page's ink, one step back: the theme's secondary colour is
        // a lavender that vanishes on the paper in the dark theme.
        color: barInk.withAlpha(170));
    // The bar is two lines now, so its height is measured from those lines at
    // the scale the reader is in, over the width the title slot really has.
    // Nothing is truncated: if the meta line wraps, the bar grows.
    final double slot = MediaQuery.sizeOf(context).width - 168;
    double linesHeight(String text, TextStyle style) {
      if (text.isEmpty) return 0;
      final TextPainter tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
      )..layout(maxWidth: slot);
      return tp.height;
    }

    // The bar plus its opaque backing is always 78 dp including the status
    // inset: the bar's own box takes what the two lines need, and the backing
    // fills the rest of the way to the next gap between the page's lines,
    // never more than ten points. Uncapped, the backing once made the bar read
    // 122.7 dp tall and he called it «البانر الي فوق كبير اوي»; shown the two,
    // he chose this one («خلاص زي ما هيا»).
    final double backing = math.min(10.0, _topBacking(context, 54.0));
    // Fixed, not measured from the two lines: the promise to the owner is a
    // bar of one height at every text size, and a bar that grows with the
    // scale breaks it at the top of the range.
    final double toolbarH = 54.0 - backing;

    // The paper of the page, not the app's background. The bars and the screen
    // behind the page were painted with the scaffold colour - a light grey that
    // has nothing to do with the mushaf - so the top and bottom of the reader
    // read as grey bands over a cream page, and stayed grey when he switched
    // the page to sand or night. His words, 29 December: «البانر الذي بالأسفل
    // والأعلى ما زال رماديًا فاتحًا ... ويجب أن يكون عند تغيّر أوضاع المظهر أن
    // يتماشى مع نفس اللون».
    final Color paper = context.pageTone.page;
    return Stack(
      children: <Widget>[
      Scaffold(
      // The page does not resize for the keyboard. A note is written over the
      // mushaf, and the mushaf is a printed page: shrinking the body to the
      // keyboard's height re-fits the page in a smaller box, so the whole page
      // scaled down and slid up while he typed, then jumped back when the
      // dialog closed (owner, 30 December: «الشاشة راح زي بتتقص وبتطلع معايا
      // لفوق شوية، وبعد ما أكتب وأسجل بترجع طبيعية»). The dialog carries its
      // own inset and sits above the keyboard by itself.
      resizeToAvoidBottomInset: false,
      backgroundColor: paper,      body: ReaderChrome(
        key: _chromeKey,
        // The bar is the reader's, not a state of one page: it comes up with the
        // page in every screen of the mushaf. He found page 1 without it while
        // pages 3 and 582 had it (29 December: «لازم الشريط يبقى واحد في كل
        // صفحات المصحف»).
        initiallyVisible: true,
        onVisibilityChanged: (bool v) {
          if (!mounted || v == _barsVisible) return;
          // No setState: the page's box no longer depends on the bars, and the
          // bars animate inside the chrome, so a tap is the chrome's own
          // business and must not rebuild the reader around it.
          _barsVisible = v;
          // The system's own bars belong with the reader's: with the bars up
          // the status and navigation bars come back, and with them gone the
          // page is the whole screen. Restored in dispose, so leaving the
          // reader never leaves the app immersive.
          _setImmersive(!v);
          // The page's head inset follows the bar: without this the first line
          // stays cut under a bar that is no longer there, or stays cut when it
          // comes back.
          setState(() {});
        },
        // The page's own paper under the bars, so a bar reads as a band of the
        // page rather than a card laid over the words.
        barColor: paper,
        // The backing stops at the next line boundary below the bar, and never
        // more than ten points past it: he saw the uncapped version and called
        // it «البانر الي فوق كبير اوي», and chose this one («خلاص زي ما هيا»).
        holdOpen: () => _pageScrolling,
        topBackingExtra: backing,
        // The pill lives above the tap layer, not under it: it must receive
        // its own tap, and the layer that toggles the bars covers the page.
        // The owner's words on 27 December: «مبتوجهنيش للصفحه الي التلاوه شغاله
        // فيها وبتفتح البانريني الي فوق والي تحت».
        foreground: _audioPage != null && _audioPage != _page && !_following
            ? Positioned(
                left: 0,
                right: 0,
                bottom: _pageFootStrip(context),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.midad.surface,
                      borderRadius: BorderRadius.circular(IqraRadius.rSm),
                      border: Border.all(color: context.midad.hairline),
                    ),
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() => _following = true);
                        _goTo(_audioPage!, follow: true);
                      },
                      icon: const Icon(Icons.graphic_eq, size: 18),
                      label: Text(_recitationLabel()),
                    ),
                  ),
                ),
              )
            : null,
        top: KeyedSubtree(
          key: _topBarKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppBar(
        // Two lines, sized from their own content: the surah on top at title
        // size, then the juz', the revelation place and the page. 44 dp was
        // the one-line bar; it is the floor here, not the height.
        toolbarHeight: toolbarH,
        foregroundColor: barInk,
        iconTheme: IconThemeData(color: barInk),
        actionsIconTheme: IconThemeData(color: barInk),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(head.title,
                      maxLines: 2, style: titleStyle),
                  // One Text per part, joined by the same « · » on screen: the
                  // page number is then a word of its own in the tree, which
                  // is what a reader (and a test) looks for after changing
                  // surah - «صفحة ٢٩٣», not a substring of a longer line.
                  // The surah's own head is printed on the page itself, with
                  // its place, its ayah count, its juz' and its page. Repeating
                  // those four facts in the bar printed the same header twice
                  // (owner, 29 December). The bar names the surah; the page
                  // says the rest.
                ],
              ),
            ),
            // A page taller than its frame at the chosen size scrolls, and this
            // says so - tappable, because a mark that looks like a button and
            // does nothing reads as broken. One tap moves the page down a
            // screenful and, from the foot, back to the top.
            if (_pageScrolls)
              Padding(
                padding: const EdgeInsets.only(right: IqraSpace.s2h),
                child: Tooltip(
                  message: Tr.t('هذه الصفحة تُمرَّر عموديًا عند هذا الحجم'),
                  child: IconButton(
                    onPressed: _scrollPageDown,
                    icon: const Icon(Icons.swap_vert),
                    iconSize: 17,
                    color: context.midad.inkTertiary,
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    // The glyph stays 17 dp; the tap target does not shrink
                    // with it.
                    constraints: const BoxConstraints(
                        minWidth: IqraSpace.s9, minHeight: IqraSpace.s9),
                  ),
                ),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const SearchPage())),
            icon: const Icon(Icons.search, size: 22),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const IndexPage())),
            icon: const Icon(Icons.list, size: 22),
          ),
          AnimatedBuilder(
            animation: Bookmarks.instance,
            builder: (context, _) {
              final here = _ayahs.isEmpty
                  ? null
                  : Bookmarks.instance.at(_ayahs.first.surah, _ayahs.first.ayah);
              return IconButton(
                tooltip: here == null ? Tr.t('أضف علامة') : Tr.t('احذف العلامة'),
                onPressed: _ayahs.isEmpty ? null : () => _toggleBookmark(context),
                icon: Icon(here == null ? Icons.bookmark_border : Icons.bookmark,
                    size: 22),
              );
            },
          ),
        ],
              ),
            ],
          ),
        ),
        bottom: // One strip at the bottom instead of two. The turns and the player
          // share it, so the page above keeps the height the pager took. The
          // height is fixed, so the page box never changes size when a
          // recitation starts.
          // 64 is the floor, not the height: the compact bar stopped being one
          // row when it gained a second line and a progress line, so a fixed
          // strip made its column overflow by 30 px. The strip takes the bar's
          // height; the floor keeps the page box steady when no recitation is
          // running and the bar is not there at all.
          KeyedSubtree(
            key: _bottomBarKey,
            child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(IqraSpace.s1, IqraSpace.s0, IqraSpace.s1, IqraSpace.s2h),
              child: Row(
                children: <Widget>[
                  // No turn arrows: the owner's decision is that a page turns
                  // by swiping it, and the two buttons only took width from
                  // the recitation banner, which now runs the full strip.
                  // The bar is always here, playing or not. It used to vanish
                  // with the recitation, so the reader had to leave the page
                  // and choose a reciter again every time the voice stopped -
                  // «الكارت بيفضل ظاهر برضه بأخر قارئ عشان مضطرش كل شوية أخرج
                  // وأختار قارئ وأرجع» (29 December, with the shipped app's own
                  // frame). Stopped, it names the reciter he last chose and
                  // starts him from this page.
                  Expanded(
                    child: Builder(builder: (BuildContext context) {
                      final AudioService a = AudioService.instance;
                      if (a.recitation != null) {
                        return MiniPlayer(
                          // The picker is opened with the place he is reading,
                          // so choosing a voice is one motion on this page and
                          // not a walk back through the surah index.
                          onPickReciter: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => RecitersPage(
                                      startSurah: _hereSurah,
                                      startAyah: _hereAyah))),
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => const PlayerPage())),
                        );
                      }
                      final Recitation? saved = RecitationCatalogue.instance
                              .byCode(Settings.instance.reciterCode) ??
                          (RecitationCatalogue.instance.all.isEmpty
                              ? null
                              : RecitationCatalogue.instance.all.first);
                      return ReciterBar(
                        name: saved?.name ?? '',
                        // Stopped as well as playing: he is inside a surah and
                        // only wants another voice, so the picker carries this
                        // page's surah and ayah with it (owner, 30 December:
                        // «السهم بيوديني لفهرس السور، أنا جوّه سورة وعايز أغيّر
                        // القارئ بس»).
                        onPick: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => RecitersPage(
                                    startSurah: _hereSurah,
                                    startAyah: _hereAyah))),
                        onPlay: saved == null
                            ? null
                            : () => _startSavedReciter(context, saved),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: Column(
          children: <Widget>[
          Expanded(
            // The page keeps the whole screen in both bar states. The two bars
            // are overlays over it, so nothing here may depend on whether they
            // are up: the page used to start under the top bar while it showed
            // and take the full screen while it was away, which meant one tap
            // resized the page box, re-fitted the page and pushed its last line
            // out of sight - what the owner described on 30 December as «الشاشة
            // مرة واحدة بتنزل، وده مش صح». The only inset left is the device's
            // own top safe area, a constant, so the surah head's ornament never
            // lands under the status bar or the camera.
            child: Padding(
              // No padding of its own: the head clearance below is the top
              // bar's measured height, which already carries the device's safe
              // area. Adding it here as well would double it, and - worse -
              // make the page's box a function of the bar state again.
              padding: EdgeInsets.zero,
              // The page box is measured here, in the slot the page really has,
              // so the pagination and the drawing can never disagree about how
              // much room there is.
              child: LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
        // A page box too small to hold a page is a state, not a retry. It used
        // to re-arm a post-frame callback every frame: the layout returned
        // early, the callback reset _laying, setState rebuilt, and the app spun
        // forever without throwing or closing - which is what a large system
        // font scale produced, and why it survived a force-close.
        if (_boxTooSmall(box)) {
          return _PageBoxTooSmall(
            onOpenDisplaySettings: () async {
              try {
                await const MethodChannel('app.iqra/notifications')
                    .invokeMethod<void>('openDisplaySettings');
              } catch (_) {
                // no settings activity: the words still tell the user what to do
              }
            },
          );
        }
        if (!_ready) {
          if (!_laying) {
            _laying = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _layOut(box).whenComplete(() {
                // Only a completed layout may re-arm the builder. If _layOut
                // bailed out early, _ready is still false and the next frame
                // would ask again - so the flag stays set and the spinner
                // stays put instead of looping.
                if (mounted && _ready) setState(() => _laying = false);
              });
            });
          }
          return const Center(child: CircularProgressIndicator());
        }
        return Stack(children: <Widget>[
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification n) {
              // The frames read this flag to decide whether to draw from their
              // picture, so a change in it has to reach them: setting a plain
              // field left them painting the text on every frame of the turn,
              // which is the cost the picture exists to remove.
              if (n is ScrollStartNotification && !_pageScrolling) {
                setState(() => _pageScrolling = true);
              }
              if (n is ScrollEndNotification && _pageScrolling) {
                setState(() => _pageScrolling = false);
              }
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              // The page either side is built and laid out before the hand
              // asks for it. Turning a page used to be the frame that paid for
              // the incoming page: its ayahs, its line boxes and the shaping
              // of fifteen lines of Uthmani text all landed in the one frame
              // the finger was moving the paper in, which is the lag the owner
              // reported twice (30 December). The work is the same; it now
              // happens while the page he is on is standing still.
              allowImplicitScrolling: true,
              itemCount: MushafLayout.instance.count,
              onPageChanged: _onPageChanged,
              itemBuilder: (BuildContext context, int i) {
                final int p = i + 1;
                // The page either side is drawn live, not from a picture. The
                // picture was a bitmap stretched into the page's slot with
                // BoxFit.fill, so any difference between the size it was
                // captured at and the size it was drawn into showed up as a
                // stretch, and the turn ended by snapping to a correctly laid
                // out page (5deef1b, reverted here). The speed it bought is
                // kept where it came from - the neighbour is measured while the
                // reader's page stands still (080af22) - and the turn draws the
                // real page from that layout.
                // The mushaf page is a fixed composition of 604 printed pages,
                // so it does not take the system text scale: at scale 2.0 the
                // type grew and the geometry did not and the page came apart.
                return MediaQuery.withNoTextScaling(
                    child: _PageFrame(
                  key: ValueKey<int>(p),
                  page: p,
                  current: p == _page,
                  topClearance: _pageHeadInset(context),
                  bottomClearance: _pageFootStrip(context),
                  highlightSurah: _audioSurah ?? _arrivalSurah,
                  highlightAyah: _audioAyah ?? _arrivalAyah,
                  onAyahTap: _showAyahSheet,
                  onLoaded: _onFrameLoaded,
                  onBox: p == _page ? _noteBox : null,
                  onScrollController: p == _page
                      ? (ScrollController? c) => _pageScrollController = c
                      : null,
                  isTurning: () => _pageScrolling,
                  onOverflow: (int q, bool over) {
                    if (!mounted || q != _page || over == _pageScrolls) return;
                    _rebuildSoon(() => _pageScrolls = over);
                  },
                ));
              },
            ),
            ),
        ]);
        }),
            ),
          ),
          // No strip is reserved for the player at the foot of the page: the
          // player bar is an overlay like the top bar, so the page's box is the
          // same size whether it is up or down (owner, 30 December: «المفروض
          // البانرين ملهمش علاقة بصفحة القراءة»).
        ],
      ),
    ),
      ),
        if (Settings.instance.mushafStep == 0 && _boxH > 0)
          Positioned(
            left: 0,
            top: 0,
            child: Offstage(
              offstage: true,
              child: SizedBox(
                width: _boxW,
                height: _boxH,
                child: MediaQuery.withNoTextScaling(
                  child: _PageFrame(
                    page: 552,
                    current: false,
                    probe: true,
                    topClearance: _pageHeadInset(context),
                    onFaceSettled: _rebuildSoon,
                    highlightSurah: null,
                    highlightAyah: null,
                    onAyahTap: (BuildContext c, Ayah a) {},
                    onLoaded: (int p, List<Ayah> a) {},
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }


  /// The surah and ayah of the page on screen: what a reciter chosen from the
  /// bar starts from, so the picker never loses the reader's place.
  int? get _hereSurah => _ayahs.isEmpty ? null : _ayahs.first.surah;
  int? get _hereAyah => _ayahs.isEmpty ? null : _ayahs.first.ayah;

  /// Starts the stored reciter from the page on screen, so a bar that is
  /// showing a name is also a way to hear it.
  Future<void> _startSavedReciter(
      BuildContext context, Recitation rec) async {
    if (_ayahs.isEmpty) return;
    // The surah the reader is on, not the one the page happens to open with.
    // A page can open with the tail of the previous surah - page 440 carries
    // فاطر 45 and then يس - and taking the page's first ayah sent a reader who
    // was in يس to فاطر's opening basmala (owner's report, 30 December: the
    // recitation played another surah's basmala before the one he asked for).
    // The last ayah on the page names the surah he is reading; the start is
    // that surah's first ayah on this page, so a mid-surah page still resumes
    // where he is rather than at the top of the surah.
    final int surahNo = _ayahs.last.surah;
    final Ayah first = _ayahs.firstWhere((Ayah a) => a.surah == surahNo);
    final List<Ayah> ayahs = await Content.instance.ayahsOfSurah(surahNo);
    if (ayahs.isEmpty) return;
    await AudioService.instance.play(
      rec: rec,
      surahNo: surahNo,
      name: surahNameFor(surahNo),
      ayahCount: ayahs.length,
      startAyah: first.ayah,
    );
    Settings.instance.reciterCode = rec.code;
    if (!context.mounted) return;
    if (AudioService.instance.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تعذّر التشغيل. التلاوة تحتاج اتصالًا بالإنترنت، '
            'والنص والتفسير والبحث تعمل بدونه.'),
      ));
    }
  }

  /// One tap opens the ayah's own panel over the page: its text, its tafsir,
  /// the source, and that ayah's actions. The mushaf stays behind it, so the
  /// reader does not lose the place they were reading.
  Future<void> _showAyahSheet(BuildContext context, Ayah a) {
    // He tapped this verse, so it is the verse he is on: the next open resumes
    // to it and the home card names it.
    unawaited(
        Settings.instance.setReadingPosition(_page, a.surah, a.ayah));
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => AyahPanel(
        ayah: a,
        onNote: () {
          Navigator.of(ctx).pop();
          showNoteEditor(context, a);
        },
        onPlay: () async {
          Navigator.of(ctx).pop();
          // A reciter is chosen once. Playback starts with the stored one and
          // only asks when there is nothing stored - being sent to the list
          // again on every tap is the app forgetting his choice.
          final Recitation? rec = RecitationCatalogue.instance
                  .byCode(Settings.instance.reciterCode) ??
              (RecitationCatalogue.instance.all.isEmpty
                  ? null
                  : RecitationCatalogue.instance.all.first);
          if (rec == null) {
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => RecitersPage(startSurah: a.surah, startAyah: a.ayah)));
            return;
          }
          final List<Ayah> ayahs = await Content.instance.ayahsOfSurah(a.surah);
          if (ayahs.isEmpty) return;
          await AudioService.instance.play(
            rec: rec,
            surahNo: a.surah,
            name: surahNameFor(a.surah),
            ayahCount: ayahs.length,
            startAyah: a.ayah,
          );
          Settings.instance.reciterCode = rec.code;
          if (!context.mounted) return;
          if (AudioService.instance.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(Tr.t('تعذّر التشغيل. التلاوة تحتاج اتصالًا بالإنترنت، '
                  'والنص والتفسير والبحث تعمل بدونه.')),
            ));
          }
        },
        onMore: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => TafsirPage(ayah: a)));
        },
      ),
    );
  }
}

/// The ayah panel: what he touched, what it means, where that comes from, and
/// what can be done with it - over the page rather than instead of it.
class AyahPanel extends StatefulWidget {
  const AyahPanel({
    super.key,
    required this.ayah,
    required this.onNote,
    required this.onPlay,
    required this.onMore,
  });
  final Ayah ayah;
  final VoidCallback onNote;
  final VoidCallback onPlay;
  final VoidCallback onMore;

  @override
  State<AyahPanel> createState() => _AyahPanelState();
}

class _AyahPanelState extends State<AyahPanel> {
  TafsirEntry? _entry;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final TafsirEntry? e = await Content.instance.tafsir(widget.ayah.number);
    if (mounted) {
      setState(() {
        _entry = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final Ayah a = widget.ayah;
    // Sized to what it holds, up to a ceiling. A fixed 72% sheet opened as a
    // wall of empty paper for a short ayah, with the four actions stranded at
    // the bottom of it; al-Fatiha is nothing but short ayahs, so that was the
    // first thing a reader would see.
    final double maxHeight = MediaQuery.of(context).size.height * 0.8;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(IqraRadius.rLg)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The shipped sheet: a short grey handle centred on its own line,
            // then the close button on the left and the ayah's name in the
            // middle. The handle used to share the row, so it sat at the right
            // edge and pushed the title off centre.
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s3h),
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(IqraSpace.s5, IqraSpace.s0, IqraSpace.s5, IqraSpace.s0),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                  Expanded(
                    child: Text(
                      '${surahNameFor(a.surah)} ${s.n(a.ayah)}',
                      textAlign: TextAlign.center,
                      style: t.titleMedium?.copyWith(color: p.ink),
                    ),
                  ),
                  // The mirror of the close button, so the title is centred on
                  // the sheet and not on the space left of the button.
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(IqraSpace.s5, IqraSpace.s2, IqraSpace.s5, IqraSpace.s5),
                children: <Widget>[
                  // What he touched, first: without it the panel reads as
                  // having opened some other ayah.
                  Container(
                    padding: const EdgeInsets.all(IqraSpace.s4),
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(IqraRadius.rMd),
                    ),
                    child: Text(
                      a.text,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.justify,
                      style: IqraMushafText.at(s.mushafStep, color: p.ink),
                    ),
                  ),
                  const SizedBox(height: IqraSpace.s4),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: IqraSpace.s7),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_entry == null)
                    Text('لا تفسير متاح لهذه الآية على هذا الجهاز.',
                        style: t.bodyMedium?.copyWith(color: p.inkSecondary))
                  else ...<Widget>[
                    Text(_entry!.text,
                        style: t.bodyMedium?.copyWith(height: 1.9)),
                    const SizedBox(height: IqraSpace.s3),
                    Text(
                      _entry!.sourceName,
                      style: t.bodySmall?.copyWith(color: p.inkTertiary),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              // The bottom inset is added, not ignored: a phone with gesture
              // navigation reserves 20-34 dp at the bottom, and without it the
              // last row of actions sits under the gesture bar - the harness
              // never shows it, the device does, and it shows him first.
              padding: EdgeInsets.fromLTRB(
                IqraSpace.s3,
                IqraSpace.s2h,
                IqraSpace.s3,
                IqraSpace.s3h + MediaQuery.of(context).viewPadding.bottom,
              ),
              // Two rows of two, not one row of four. The four actions measure
              // 416 dp at this style against a 358 dp content width - the row
              // overflowed by tens of pixels and the last action sat off the
              // edge. Wrapping keeps every label at its full size and every
              // action reachable, which is the trade he has already ruled on:
              // no horizontal scrolling, «المزيد» always visible, no smaller
              // type in the densest text on the screen.
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _PanelAction(
                            icon: Icons.play_circle_outline,
                            label: Tr.t('تشغيل من هنا'),
                            onTap: widget.onPlay),
                      ),
                      Expanded(
                        child: _PanelAction(
                            icon: Icons.edit_note,
                            label: Tr.t('الملاحظة'),
                            onTap: widget.onNote),
                      ),
                    ],
                  ),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _PanelAction(
                            icon: Icons.share_outlined,
                            label: 'المشاركة',
                            onTap: () => shareAyah(a)),
                      ),
                      Expanded(
                        child: _PanelAction(
                            icon: Icons.more_horiz,
                            label: 'المزيد',
                            onTap: widget.onMore),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelAction extends StatelessWidget {
  const _PanelAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(IqraRadius.rSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s3, vertical: IqraSpace.s2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 20, color: p.inkSecondary),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

/// Shares one ayah: its text, its reference, and the app's own line.
Future<void> shareAyah(Ayah a) async {
  final s = Settings.instance;
  final text = '${a.text}\n\n'
      '${surahNameFor(a.surah)} · ${Tr.t('الآية {n}', <String, String>{'n': s.n(a.ayah)})}'
      '\n$appShareText';
  try {
    const MethodChannel channel = MethodChannel('app.iqra/notifications');
    await channel.invokeMethod<bool>('share', <String, String>{'text': text});
  } catch (_) {}
}

final Map<int, String> _names = <int, String>{};

/// The surah's name as the mushaf prints it, for screens outside this file.
/// A surah's name for the app's own chrome: the index, a bookmark, a search
/// result, a share line, the player. English when English is chosen, because a
/// name is chrome - the mushaf's own header keeps the Arabic, and that one goes
/// through [_surahNameOf] instead.
String surahNameFor(int surah) {
  if (Tr.isEnglish) {
    final String? en =
        surah >= 1 && surah <= kSurahNamesEn.length ? kSurahNamesEn[surah - 1] : null;
    if (en != null && en.isNotEmpty) return en;
  }
  return _names[surah] ?? '';
}
/// The hub card's rule, drawn from the surah end each time the list is
/// entered.
///
/// It listens to [QuranEntry.count] and nothing else, so a rebuild, a scroll or
/// a settings change leaves the line where it is; only the two real entries -
/// the tab, and a return from a screen pushed over the list - restart it.
/// The hub card comes in from the right when the tab is entered.
///
/// The owner's note on 29 December: the card should arrive from the reading
/// side, the way the shipped app brings it in, not appear fully formed. It runs
/// on the first build and again on every entry into the tab, which is what
/// [QuranEntry.count] counts.
class _SlideInFromStart extends StatefulWidget {
  const _SlideInFromStart({required this.child});
  final Widget child;

  @override
  State<_SlideInFromStart> createState() => _SlideInFromStartState();
}

class _SlideInFromStartState extends State<_SlideInFromStart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  late final Animation<double> _ease = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    QuranEntry.count.addListener(_again);
  }

  @override
  void dispose() {
    QuranEntry.count.removeListener(_again);
    _c.dispose();
    super.dispose();
  }

  void _again() {
    if (!mounted || !TickerMode.of(context)) return;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ease,
      builder: (BuildContext context, Widget? child) {
        final double v = _ease.value;
        return Opacity(
          opacity: 0.001 + 0.999 * v,
          // +x is the right-hand side, where the reading starts in Arabic.
          child: Transform.translate(offset: Offset(36 * (1 - v), 0), child: child),
        );
      },
      child: widget.child,
    );
  }
}

class _HubRule extends StatefulWidget {
  const _HubRule();

  @override
  State<_HubRule> createState() => _HubRuleState();
}

class _HubRuleState extends State<_HubRule>
    with SingleTickerProviderStateMixin {
  /// The rule is drawn once, from the start of the line to its end, as the tab
  /// comes in - and then it stays still.
  ///
  /// The owner's word, 30 December: «الخط المفروض كأنه بيتحمل أول لما تيجي تدوس
  /// على التاب بتاعتها، فهتلاقيه مرة واحدة بيحمل من اليمين للشمال بس». What was
  /// here before was a light band travelling along the rule three times, which
  /// he read as a loading bar and rejected twice.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..forward();

  /// Whether the route this rule lives on was animating last time the
  /// dependencies changed: a controller started while the route is covered
  /// runs against a muted ticker and freezes wherever it was.
  bool _ticking = true;

  @override
  void initState() {
    super.initState();
    QuranEntry.count.addListener(_again);
    // The draw belongs to entering the tab, not to the app starting: the shell
    // builds all five tabs at launch, so a controller started here ran once,
    // invisibly, and the line was already complete the first time the owner
    // looked at it.
    RootShell.tab.addListener(_onTab);
  }

  void _onTab() {
    if (RootShell.tab.value == 2) _again();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool ticking = TickerMode.of(context);
    if (ticking && !_ticking) _clock.forward(from: 0);
    _ticking = ticking;
  }

  @override
  void dispose() {
    QuranEntry.count.removeListener(_again);
    RootShell.tab.removeListener(_onTab);
    _clock.dispose();
    super.dispose();
  }

  void _again() {
    if (!mounted || !TickerMode.of(context)) return;
    _clock.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final Color ink = _hubInk(Theme.of(context).brightness);
    return AnimatedBuilder(
      animation: _clock,
      builder: (BuildContext context, Widget? _) => FractionallySizedBox(
        key: const ValueKey<String>('hub-rule'),
        // Right to left: the line is drawn from the start of the Arabic line,
        // which is the right edge, towards the left.
        alignment: AlignmentDirectional.centerEnd,
        widthFactor: Curves.easeOutCubic.transform(_clock.value),
        child: SizedBox(
          height: 2.8,
          child: ColoredBox(color: ink),
        ),
      ),
    );
  }
}

/// The card's rule and the word «المصحف» share this colour: the marker at full
/// strength. 240 alpha read as a slightly faded line beside a solid word, so
/// the owner's third pass on 30 December settled it at the plain colour, and
/// the rule was thickened to 2.8 dp to match.
Color _hubInk(Brightness b) => b == Brightness.dark
    ? IqraPageColors.nightMarker
    : IqraPageColors.paperMarker;

/// The surahs, read once at startup: names for the band and for the hub, and
/// the revelation place and ayah count for the band's metadata line.
final Map<int, Surah> _surahRows = <int, Surah>{};

/// A surah's ayah count from the rows read at startup, or 0 when the surah is
/// not cached. Used where a count is needed without a database round trip.
int surahAyahCountFor(int surah) => _surahRows[surah]?.ayahCount ?? 0;

Future<void> cacheSurahNames() async {
  final list = await Content.instance.surahs();
  for (final s in list) {
    _names[s.number] = s.displayName;
    _surahRows[s.number] = s;
  }
}

class TafsirPage extends StatefulWidget {
  const TafsirPage({super.key, required this.ayah});
  final Ayah ayah;
  @override
  State<TafsirPage> createState() => _TafsirPageState();
}

class _TafsirPageState extends State<TafsirPage> {
  TafsirEntry? _entry;
  bool _loading = true;
  String _source = 'mokhtasar';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final e = await Content.instance.tafsir(widget.ayah.number, source: _source);
    if (mounted) {
      setState(() {
        _entry = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final tone = context.pageTone;
    final s = Settings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('التفسير')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(IqraSpace.s5),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(IqraSpace.s5),
                  decoration: BoxDecoration(
                    color: tone.page,
                    borderRadius: BorderRadius.circular(IqraRadius.rMd),
                    border: Border.all(color: tone.rule),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text('${Tr.t(_names[widget.ayah.surah] ?? '')} · ${Tr.t('الآية {n}', <String, String>{'n': s.n(widget.ayah.ayah)})}',
                          style: t.labelMedium?.copyWith(color: tone.marker)),
                      const SizedBox(height: 8),
                      Text(widget.ayah.text,
                          style: IqraMushafText.at(s.mushafStep, color: tone.ink)),
                    ],
                  ),
                ),
                const SizedBox(height: IqraSpace.s4),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(_entry?.sourceName ?? Tr.t('لا يوجد تفسير'),
                          style: t.labelLarge),
                    ),
                    DropdownButton<String>(
                      value: _source,
                      underline: SizedBox.shrink(),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'mokhtasar', child: Text(Tr.t('المختصر'))),
                        DropdownMenuItem(value: 'saadi', child: Text(Tr.t('السعدي'))),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _source = v);
                        _load();
                      },
                    ),
                  ],
                ),
                if (_entry == null)
                  EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: Tr.t('لا يوجد تفسير لهذه الآية'),
                    message: Tr.t('في هذا المصدر. جرّب مصدرًا آخر.'),
                    actionLabel: _source == 'mokhtasar' ? 'السعدي' : 'المختصر',
                    onAction: () {
                      setState(() => _source = _source == 'mokhtasar' ? 'saadi' : 'mokhtasar');
                      _load();
                    },
                  )
                else ...<Widget>[
                  if (_entry!.isPassage)
                    Container(
                      margin: const EdgeInsets.only(bottom: IqraSpace.s3),
                      padding: const EdgeInsets.all(IqraSpace.s4),
                      decoration: BoxDecoration(
                        color: p.warningContainer,
                        borderRadius: BorderRadius.circular(IqraRadius.rSm),
                      ),
                      child: Text(
                        Tr.t('هذا التفسير يغطي مقطعًا من الآية {a} إلى {b}، وليس هذه الآية وحدها.',
                          <String, String>{
                            'a': s.n(_entry!.passageStart),
                            'b': s.n(_entry!.passageEnd),
                          }),
                        style: t.bodySmall?.copyWith(height: 1.6),
                      ),
                    ),
                  Text(_entry!.text, style: t.bodyLarge?.copyWith(height: 1.75)),
                  if (_entry!.footnotes != null && _entry!.footnotes!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: IqraSpace.s4),
                    Text(_entry!.footnotes!,
                        style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                  ],
                ],
                const SizedBox(height: IqraSpace.s7),
              ],
            ),
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  List<SearchHit>? _results;
  bool _busy = false;
  String _query = '';

  Future<void> _run(String q) async {
    setState(() {
      _busy = true;
      _query = q;
    });
    final hits = await Content.instance.search(q);
    if (mounted) {
      setState(() {
        _results = hits;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('البحث القرآني'))),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(IqraSpace.s4),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: _run,
              decoration: InputDecoration(
                hintText: Tr.t('ابحث عن كلمة أو عبارة'),
                prefixIcon: Icon(Icons.search, size: 20),
              ),
            ),
          ),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _results == null
                ? EmptyState(
                    icon: Icons.search,
                    title: Tr.t('ابحث في المصحف'),
                    message: Tr.t('يتجاهل البحث التشكيل وصور الألف.'),
                  )
                : _results!.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off,
                        title: Tr.t('لا نتائج لـ «{q}»', <String, String>{'q': _query}),
                        message: Tr.t('جرّب كلمة أخرى أو صيغة أقصر.'),
                      )
                    : ListView.separated(
                        itemCount: _results!.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final h = _results![i];
                          return ListTile(
                            title: Text(
                              '${Tr.t(_names[h.ayah.surah] ?? '')} · ${Tr.t('الآية {n}', <String, String>{'n': Settings.instance.n(h.ayah.ayah)})}',
                              style: t.labelLarge,
                            ),
                            subtitle: Text(
                              h.ayah.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: IqraMushafText.at(0),
                            ),
                            onTap: () => openReader(context,
                                surah: h.ayah.surah, ayah: h.ayah.ayah),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class RecitersPage extends StatefulWidget {
  const RecitersPage({super.key, this.startSurah, this.startAyah});

  /// When set, choosing a reciter plays this surah from this ayah directly -
  /// the reader tapped an ayah and asked to start from there, so making him
  /// pick the surah again would lose the place he chose.
  final int? startSurah;
  final int? startAyah;

  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage> {
  String _query = '';

  /// Changes the voice on the session that is already playing: same surah,
  /// same ayah, same page, and still playing if it was playing. Then it goes
  /// back to the reader in one pop rather than unwinding the picker flow.
  Future<void> _swapReciter(
      BuildContext context, Recitation r, int surahNo) async {
    final AudioService a = AudioService.instance;
    final int startAyah = a.currentAyah ?? 1;
    final bool wasPlaying = a.isPlaying;
    Settings.instance.reciterCode = r.code;
    // Choosing a voice is a setting, not a play button: with nothing playing
    // the session stays stopped (owner, 30 December: «أي تغيير في الإعدادات
    // (قارئ، سرعة، تكرار) ما يشغّلش حاجة»). Only a session that was already
    // playing carries on with the new voice.
    // Back to the reading first. The choice is the navigation, and a stream
    // that fails to start must never leave him inside the picker: the service
    // records its own error and the reader shows the bar it always shows.
    if (context.mounted) {
      if (ReaderPage.isOpen) {
        Navigator.of(context).popUntil((Route<dynamic> route) =>
            route.settings.name == ReaderPage.routeName);
      } else {
        Navigator.of(context).pop();
      }
    }
    if (!wasPlaying) return;
    final List<Ayah> ayahs = await Content.instance.ayahsOfSurah(surahNo);
    if (ayahs.isEmpty) return;
    try {
      await a.play(
        rec: r,
        surahNo: surahNo,
        name: surahNameFor(surahNo),
        ayahCount: ayahs.length,
        startAyah: startAyah,
      );
    } catch (_) {
      // The service owns its error state; the reading is already back.
    }
  }

  /// Choosing a reciter from the reader's own arrow: the choice only.
  ///
  /// It used to start the recitation on the spot, from the page he was reading,
  /// and the owner's ruling on 30 December is that this is wrong twice over: he
  /// is still deciding where to start from, and nothing but his own press of
  /// play may start audio («المفروض اختيار القارئ يختار القارئ بس ويقف»). So
  /// the voice is stored, the picker closes, and the reader is where he was
  /// with the new name in the strip - stopped.
  Future<void> _selectReciter(BuildContext context, Recitation r) async {
    final int surahNo = widget.startSurah!;
    Settings.instance.reciterCode = r.code;
    if (!context.mounted) return;
    // The recitation path always ends on the page that is playing. Choosing the
    // surah used to leave the man in the player, having never seen the mushaf:
    // the choice itself is the navigation.
    final int at = widget.startAyah ?? 1;
    if (ReaderPage.isOpen) {
      // He came from inside the reader: go back to it, do not stack another.
      // The open page already follows the recitation, so it arrives at what is
      // playing without being told.
      Navigator.of(context).popUntil(
          (Route<dynamic> route) => route.settings.name == ReaderPage.routeName);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: ReaderPage.routeName),
        builder: (_) => ReaderPage(surah: surahNo, ayah: at),
      ),
      (Route<dynamic> route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final List<Recitation> all = RecitationCatalogue.instance.complete;
    final String q = foldArabic(_query);
    final List<Recitation> list = q.isEmpty
        ? all
        : all
            .where((Recitation r) => foldArabic(r.name).contains(q))
            .toList(growable: false);
    // One tier: every recitation in the list is one the host publishes with
    // its timings, so every one highlights. Nothing to order, nothing to label.
    final List<Recitation> ordered = list;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('القراء'))),
      body: all.isEmpty
          ? EmptyState(
              icon: Icons.mic_none,
              title: Tr.t('قائمة القراء غير محمّلة'),
              message: Tr.t('لم تُقرأ قائمة التلاوات المرفقة.'),
            )
          : Column(children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s5, IqraSpace.s3, IqraSpace.s5, IqraSpace.s2),
                child: TextField(
                  onChanged: (String v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: Tr.t('ابحث باسم القارئ'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: Tr.t('مسح'),
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() => _query = ''),
                          ),
                    isDense: true,
                  ),
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(IqraSpace.s6),
                  child: Text(
                    Tr.t('لا قارئ بهذا الاسم. القائمة تعرض {n} قارئًا.',
                    <String, String>{'n': Settings.instance.n(all.length)}),
                    style: t.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              Expanded(
                child: ListView.builder(
              itemCount: ordered.length,
              itemBuilder: (context, i) {
                final r = ordered[i];
                return Column(
                  children: <Widget>[
                ListTile(
                  onTap: () {
                    // A session already exists: changing the voice is one
                    // motion. The reciter is swapped on the surah and ayah
                    // that are live and the picker pops back to the reader,
                    // instead of pushing the surah wizard again and walking
                    // him back through every step he already took.
                    final AudioService live = AudioService.instance;
                    final int? liveSurah = live.surah;
                    if (live.recitation != null && liveSurah != null) {
                      _swapReciter(context, r, liveSurah);
                      return;
                    }
                    if (widget.startSurah == null) {
                      Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => SurahPickerPage(recitation: r)));
                      return;
                    }
                    _selectReciter(context, r);
                  },
                  // The name is the reciter, whole, on one line: «مشاري راشد
                  // العفاسي» is how he is known, and a shortened or wrapped
                  // name is a different person on a list of thirteen. It scales
                  // down to fit rather than wrapping or trailing off.
                  title: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(r.name, style: t.bodyLarge, maxLines: 1),
                  ),
                  subtitle: Text('${r.style} · ${Tr.t('تُظلَّل الآية الجارية')}',
                      style: t.bodySmall),
                  trailing: Icon(
                    r.highlightAvailable ? Icons.graphic_eq : Icons.play_arrow,
                    size: 20,
                    color: p.prayerNext,
                  ),
                ),
                Divider(height: 1, color: p.hairline),
                  ],
                );
              },
                ),
              ),
              // Said once, where a reader chooses a reciter: the audio is
              // streamed, never stored, so a reader without a connection hears
              // nothing - and should know why before tapping.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s6, IqraSpace.s2, IqraSpace.s6, IqraSpace.s4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.cloud_outlined, size: 16, color: p.inkTertiary),
                    const SizedBox(width: IqraSpace.s3),
                    Expanded(
                      child: Text(
                        Tr.t('التلاوات تُبثّ من الشبكة ولا تُحفظ على الجهاز؛ تحتاج اتصالًا للاستماع.'),
                        style: t.bodySmall?.copyWith(
                            color: p.inkTertiary, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
    );
  }
}


/// Is a bookmark's title the surah's own name? Compared without the marks, so
/// "يس" typed by hand matches the database's "يٰسٓ" and the meta line can drop
/// the name instead of printing it twice.
bool _sameSurahName(String a, String b) => _stripMarks(a) == _stripMarks(b);

String _stripMarks(String input) => input
    .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
    .trim();

/// Compare two ayah strings ignoring the vowel marks the two fields may spell
/// differently, so "is this ayah the basmala" is answered by content.
String _bare(String input) =>
    input.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]'), '').trim();

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('العلامات'))),
      body: AnimatedBuilder(
        animation: Bookmarks.instance,
        builder: (context, _) {
          final items = Bookmarks.instance.items;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(IqraSpace.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.bookmark_border, size: 44, color: p.inkTertiary),
                    const SizedBox(height: 12),
                    Text(Tr.t('لا علامات بعد'), style: t.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      Tr.t('افتح المصحف وأضف علامة من شريط الصفحة، وسمِّها كما تشاء.'),
                      textAlign: TextAlign.center,
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(IqraSpace.s5),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: IqraSpace.s2),
            itemBuilder: (context, i) {
              final b = items[i];
              return IqraCard(
                padding: const EdgeInsets.all(IqraSpace.s4h),
                onTap: () => openReader(context, surah: b.surah, ayah: b.ayah),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(b.name, style: t.bodyLarge),
                          const SizedBox(height: 2),
                          Text(
                            // The surah name is on the meta line only when the
                            // title is something else; a bookmark named after
                            // its surah should not say it twice.
                            <String>[
                              if (!_sameSurahName(b.name, _names[b.surah] ?? ''))
                                _names[b.surah] ?? '',
                              Tr.t('الآية {n}', <String, String>{'n': Settings.instance.n(b.ayah)}),
                              // The page is computed now: a stored page number
                              // would be a lie after a change of page box.
                              Tr.t('صفحة {n}', <String, String>{
                'n': Settings.instance.n(MushafLayout.instance.ready
                    ? MushafLayout.instance.pageOfAyah(b.surah, b.ayah)
                    : b.page),
              }),
                            ].where((String s) => s.isNotEmpty).join(' · '),
                            style: t.bodySmall,
                          ),
                          Text(fmtGregorian(b.createdAt, latin: Settings.instance.latinDigits),
                              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'rename') {
                          final controller = TextEditingController(text: b.name);
                          final name = await showDialog<String>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(Tr.t('تعديل الاسم')),
                              content: TextField(
                                  controller: controller, autofocus: true),
                              actions: <Widget>[
                                TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(),
                                    child: const Text('إلغاء')),
                                FilledButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(controller.text.trim()),
                                    child: const Text('حفظ')),
                              ],
                            ),
                          );
                          if (name != null && name.isNotEmpty) {
                            await Bookmarks.instance.rename(b.id, name);
                          }
                        } else if (v == 'delete') {
                          await Bookmarks.instance.remove(b.id);
                        }
                      },
                      itemBuilder: (context) => <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(value: 'rename', child: Text(Tr.t('تعديل الاسم'))),
                        PopupMenuItem<String>(value: 'delete', child: Text('حذف')),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}


/// The note editor: one note per ayah, saved over the old one if it exists.
Future<void> showNoteEditor(BuildContext context, Ayah ayah) async {
  final existing = Notes.instance.byAyah(ayah.surah, ayah.ayah);
  final controller = TextEditingController(text: existing?.text ?? '');
  final action = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(Tr.t('ملاحظة على {s} · {n}', <String, String>{
                    's': surahNameFor(ayah.surah),
                    'n': Settings.instance.n(ayah.ayah),
                  })),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 5,
        minLines: 3,
        textAlignVertical: TextAlignVertical.top,
        decoration: InputDecoration(hintText: Tr.t('اكتب ملاحظتك هنا')),
      ),
      actions: <Widget>[
        if (existing != null)
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('delete'),
            child: const Text('حذف'),
          ),
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop('save'),
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
  if (action == 'delete' && existing != null) {
    await Notes.instance.remove(existing.id);
    return;
  }
  if (action != 'save') return;
  final text = controller.text.trim();
  if (text.isEmpty) return;
  await Notes.instance.save(
    surah: ayah.surah,
    ayah: ayah.ayah,
    page: ayah.page,
    text: text,
  );
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: const Text('الملاحظات')),
      body: AnimatedBuilder(
        animation: Notes.instance,
        builder: (context, _) {
          final items = Notes.instance.items;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(IqraSpace.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.edit_note, size: 44, color: p.inkTertiary),
                    const SizedBox(height: 12),
                    Text(Tr.t('لا ملاحظات بعد'), style: t.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      Tr.t('اضغط رقم الآية في المصحف ثم «أضف ملاحظة».'),
                      textAlign: TextAlign.center,
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(IqraSpace.s5),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: IqraSpace.s2),
            itemBuilder: (context, i) {
              final n = items[i];
              return IqraCard(
                padding: const EdgeInsets.all(IqraSpace.s4h),
                onTap: () => openReader(context, surah: n.surah, ayah: n.ayah),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(n.text, style: t.bodyLarge?.copyWith(height: 1.6)),
                          const SizedBox(height: 6),
                          Text(
                            '${Tr.t(_names[n.surah] ?? '')} · ${Tr.t('الآية {n}', <String, String>{'n': Settings.instance.n(n.ayah)})} · '
                            '${Tr.t('صفحة {n}', <String, String>{'n': Settings.instance.n(n.page)})}',
                            style: t.bodySmall?.copyWith(color: p.inkTertiary),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'edit') {
                          final a = await Content.instance.ayahAt(n.surah, n.ayah);
                          if (a != null && context.mounted) {
                            await showNoteEditor(context, a);
                          }
                        } else if (v == 'delete') {
                          await Notes.instance.remove(n.id);
                        }
                      },
                      itemBuilder: (context) => <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(value: 'edit', child: Text(Tr.t('تعديل'))),
                        PopupMenuItem<String>(value: 'delete', child: Text('حذف')),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}



/// Split a string into runs of Arabic-Indic numerals and everything else, so a
/// line can set its numbers in the scripture face and its words in the
/// interface face without changing a single character of the text.

/// The surah heading. The name stands alone in the mushaf's own face, inside a
/// band that takes its width from the string itself, so ص and الْمُطَفِّفِين
/// both sit correctly. The ornament stays quieter than the scripture below it:
/// one hairline above and below, and a small diamond at each end.

/// How a page fills its frame: one glyph size for the whole mushaf, and the
/// leading computed per page from the card's real content box and the number of
/// lines the page actually produces. Sparse pages get airier lines, dense pages
/// tighter ones, and the block is centred when the airiness hits its ceiling so
/// a short page does not leave a hole under the text.
/// How far past its box a page may run and still be drawn as it is, in dp.
/// The frame's own bottom padding absorbs this much, so nothing is clipped and
/// nothing needs a scroll view. Measured: eleven of the fifteen pages that
/// overflow at the shipping size are over by 1.1 dp - the per-line rounding
/// term - so they disappear from the count without a visible change.
const double kPageAbsorbDp = 2.0;

class MushafPageLayout {
  const MushafPageLayout(this.style, this.topPad,
      {this.overflow = false,
      this.fill = 1,
      this.overflowBy = 0,
      this.topGap = 0,
      this.gapAfterBand = false,
      this.lines = 0,
      this.capacity = 0,
      this.needed = 0,
      this.box = 0});
  final TextStyle style;
  final double topPad;

  /// The height the page's words were actually laid out in, in dp.
  ///
  /// Whoever lays the page out owns the box, and everyone who needs it reads
  /// this: the default face is computed from it, so no second place works out
  /// a usable height of its own. It was `height - fixed - 12`, and `fixed`
  /// differs page to page, which is why a constant could not stand in for it.
  final double box;

  /// The height the page's own content needs, in dp, when it is drawn from the
  /// print's division: the bands and basmalas plus fifteen lines at the print's
  /// pitch. The page is centred in whatever box it gets, and this is what the
  /// centring measures against.
  final double needed;

  /// How much of the content box the drawn block uses, 0..1.
  final double fill;

  /// True when the running text needed more room than the leading floor allows:
  /// the page cannot hold what it was given. The paginator asks this of every
  /// candidate page instead of guessing from the line count.
  final bool overflow;

  /// How far past the content box the page runs, in dp, when it overflows.
  /// Zero otherwise. This is what says whether a scrolling page is over by a
  /// line or by three, which decides whether the size is wrong or the page is
  /// simply the densest one in the mushaf.
  final double overflowBy;

  /// Empty space above the block on a short page, in dp. Zero on a body page.
  final double topGap;

  /// Whether [topGap] goes below the band (the band stays at the top) or above
  /// it (the band and the block move down together, as the print does).
  final bool gapAfterBand;

  /// How many lines of running text this page needs at this width, measured -
  /// not the print's 15. A wider face wraps into more lines than the print did,
  /// and this is the number that says by how much.
  final double lines;

  /// How many whole lines the content box holds at this pitch.
  final int capacity;
}

const double mushafPitchRatio = 1.98;

/// The floor on leading, as a multiple of the glyph size. A page whose own line
/// count cannot be spread over the page's height at this ratio is set too tight
/// to read, and the size that leaves every page above the floor is the size the
/// mushaf is set at.
const double kMushafMinPitchRatio = 1.5;

/// The ceiling on leading, as a multiple of the glyph size. Above this a page
/// is not filled, it is inflated - the print leaves a short page short instead
/// of spreading its words down the paper, and page 2 of the Madinah mushaf ends
/// at 48.6% of the page for exactly that reason.
/// The tightest leading a short page may be set at while it is grown to fill
/// the paper. Below this the words stop reading as a mushaf page and start
/// reading as a packed column, so the search takes the largest face that still
/// keeps this much air between the lines.
/// The print's own page carries fifteen lines. A page that draws more is set
/// tighter rather than renumbered.
const double kPrintLinesPerPage = 15;

const double kShortPageMinLeading = 2.0;

const double kMushafMaxFaceGrowth = 1.35;
const double kMushafMaxPitchRatio = 2.21;

/// The ceiling for a page that carries the print's full fifteen lines. Such a
/// page is a full page, and the print runs it to the foot of the paper: our
/// page 26 stopped at 81.6% of the screen where the owner's own frame runs to
/// 98%, which is the defect he reported as «صفحات القرآن ليس مقاس التطبيق
/// القديم». The 2.21 ceiling stays for the short pages it was written for.
const double kMushafFillPitchRatio = 2.9;
/// The band the printed page keeps its baseline pitch in, as a multiple of the
/// glyph height. Read by the fit test to describe that band; the page itself
/// measures its own content rather than clamping to these.
@visibleForTesting
const double mushafLeadingFloor = 0.85;
@visibleForTesting
const double mushafLeadingCeiling = 1.45;

/// How a page places its block when the surah ends on it and the page is
/// short. Only pages 1 and 2 are short this way in the print: page 1 is
/// al-Fatiha with the whole frame below it empty, page 2 is al-Baqarah's first
/// five ayahs. From page 3 on every page starts on the same top line, because
/// a hafiz reads by position.
enum ShortPagePlacement {
  /// The block starts at the top line, as a body page does.
  top,

  /// The band stays at the top and the block is centred in the space below it.
  centreBelowBand,

  /// The print's own composition, measured off the Madinah scan: the surah
  /// band's top edge sits at 34.8% of the page height and the block follows it,
  /// so the space above the band is the ornament's - here it is paper.
  printComposition,

  /// The whole page - the surah's head and the words under it - as one block,
  /// centred in the paper. Page 1 is the print's own composed page, and the
  /// owner's rule on 29 December is that الفاتحة sits in the middle of the
  /// sheet («الفاتحة تبدأ من منتصف الصفحة»), with the head kept next to the
  /// words it names instead of pinned to the top of the screen.
  centreAll,
}

/// Which placement the reader uses for pages 1 and 2.
///
/// Chosen from two rendered frames on 25 Dec 2026: the print's composition, so
/// the band and the block are one group in the lower middle of the page. The
/// alternative - the band at the top and the block centred in the space below
/// it - put the band 240 dp away from the words it names and read as three
/// zones instead of one composed page. Both land within 0.3 of a point of each
/// other on where the text sits; only the band's position differs.
ShortPagePlacement shortPagePlacement = ShortPagePlacement.printComposition;

MushafPageLayout mushafPageLayout({
  required List<MushafSection> sections,
  required TextStyle base,
  required double width,
  required double height,
  required TextScaler scaler,
  ShortPagePlacement placement = ShortPagePlacement.top,
  /// The print's own line count for this page, when the page is drawn from the
  /// print's division. With it the pitch stops being derived from the content:
  /// it is the box over the number of lines, one number for every page, and
  /// the glyph is sized to fit inside it rather than the pitch to the glyph.
  int? printLines,
  /// The print's line pitch, handed in when the caller has already set the
  /// face from the widest line in the book. With it the pitch is not derived
  /// from the box at all: it is 2.58 faces, the print's own ratio.
  double? printPitch,
  /// The pitch the page is set at when it is wrapped rather than laid on a
  /// division: the shipped app's own leading, 2.58 faces.
  double? fixedPitch,
  /// The page's sections rebuilt at a candidate face. A short page is fitted by
  /// trying faces, and the words carry the face in their own spans, so the
  /// caller has to be able to set them again at the size being tried.
  List<MushafSection> Function(TextStyle style)? sectionsAt,
}) {
  final double size = base.fontSize ?? IqraMushafType.mushafFit.size;
  final double nominal = size * (base.height ?? 1.9);
  // Everything that is not running text: headers and basmala lines.
  // The two measures below are closures because a short page is set by trying
  // faces: the page has to reach the foot of the paper, and how many lines a
  // face wraps into is only knowable by laying the words out at that face. A
  // page of seven verses at the printed size can hold its seven lines at a
  // much larger face than the printed one, and only measurement says how much
  // larger before the verses start wrapping and the page needs more lines.
  double measureFixed(List<MushafSection> secs, TextStyle st) {
    final double stSize = st.fontSize ?? size;
    double out = 0;
    for (final MushafSection sec in secs) {
      if (sec.showBand) out += SurahBand.extent + 2;
      if (sec.bismillah != null) {
        final TextStyle bis = st.copyWith(fontSize: stSize - 1);
        final TextPainter bp = TextPainter(
          text: TextSpan(text: sec.bismillah, style: bis),
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          textScaler: scaler,
          strutStyle: mushafStrut(bis),
          textHeightBehavior: const TextHeightBehavior(),
        )..layout(maxWidth: width);
        out += 12 + bp.height;
        bp.dispose();
      }
    }
    return out;
  }

  double measureText(List<MushafSection> secs, TextStyle st) {
    double out = 0;
    for (final MushafSection sec in secs) {
      final TextPainter tp = TextPainter(
        text: TextSpan(children: sec.spans, style: st),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        strutStyle: mushafStrut(st),
        textHeightBehavior: const TextHeightBehavior(),
      );
      tp.setPlaceholderDimensions(sec.placeholders);
      tp.layout(maxWidth: width);
      out += tp.height;
      tp.dispose();
    }
    return out;
  }

  double fixed = 0;
  double textNominal = 0;
  for (final MushafSection sec in sections) {
    // Two dp per header line is layout rounding, not decoration: the band and
    // the basmala each render a hair taller than their nominal box, and a page
    // carrying three surahs (page 604 carries الإخلاص والفلق والناس) accumulated
    // enough of that to push its last line under the card's edge - measured at
    // 637 dp of content in a 633 dp box.
    if (sec.showBand) fixed += SurahBand.extent + 2;
    // The basmala line is measured, not estimated. The estimate it replaces
    // (12 + (size-1) x leading) came out 12 dp short of the drawn line, and
    // page 604 - three surahs, three bands, three basmalas - accumulated
    // three of those and pushed its last line 12 dp past the card's edge.
    // The line is a Text.rich in the base style at one point smaller with a
    // forced strut and 12 dp of its own padding, so it is laid out here with
    // the same four facts.
    if (sec.bismillah != null) {
      final TextStyle bis = base.copyWith(fontSize: size - 1);
      final TextPainter bp = TextPainter(
        text: TextSpan(text: sec.bismillah, style: bis),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        strutStyle: mushafStrut(bis),
        textHeightBehavior: const TextHeightBehavior(),
      )..layout(maxWidth: width);
      fixed += 12 + bp.height;
      bp.dispose();
    }
    final TextPainter tp = TextPainter(
      text: TextSpan(children: sec.spans, style: base),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      textScaler: scaler,
      strutStyle: mushafStrut(base),
      textHeightBehavior: const TextHeightBehavior(),
    );
    tp.setPlaceholderDimensions(sec.placeholders);
    tp.layout(maxWidth: width);
    textNominal += tp.height;
    tp.dispose();
  }
  // Whole lines, rounded up. This was the measured height divided by the
  // nominal leading, which is a fraction - 21.8 lines on page 552 - and a
  // fraction under-counts what the paragraph actually draws. The run always
  // paints a whole number of lines, so the model has to as well: at step 2 that
  // page draws 22 lines of 32.0 dp in a 702.0 dp box, 2.0 dp past the edge,
  // while a fractional 21.8 said it fitted.
  final double lines =
      nominal <= 0 ? 1 : (textNominal / nominal).ceilToDouble().clamp(1, 400);
  // One pitch for the whole mushaf, derived from the face's ink. The page is
  // full up to the last whole line that fits at it, and a run that would need
  // more lines than that does not belong on this page.
  // The pitch is not a constant any more: it is whatever makes THIS page's own
  // line count reach the foot of the page. A page with few lines gets looser
  // leading instead of a dead band at the bottom, which is what the printed
  // mushaf does and what the owner asked for - «يملي الصفحه مفيش حته فاضيه».
  // Each line's box also rounds up in layout by up to a pixel and a half, and
  // that rounding is per line, so it is reserved before the division.
  final double usable =
      math.max(1, height - fixed - (printLines ?? lines) * 1.5);
  if (printLines != null) {
    // One pitch for the whole mushaf: the page's own box over the print's own
    // fifteen lines. Nothing here is measured from the words, so two pages of
    // the same book cannot disagree about their leading.
    // A hair of paper under the last line: the print leaves one, and a line
    // whose descenders sit on the edge reads as cut even when it is whole.
    // The print gives every page fifteen lines. A page whose own words need
    // sixteen at this face keeps its page number - the division is sacred - and
    // takes a slightly tighter pitch instead, so the sixteenth line lands above
    // the recitation card rather than under it (owner, 29 December).
    final double pitch =
        // The print gives every page fifteen lines, and the pitch is the box
        // divided by those fifteen - not by how many lines this face happens to
        // wrap into. Dividing by the real count (9344963, 29 December) made a
        // bigger face add lines to the same box instead of making the page
        // taller: measured, the type grew 49% from the first step to the last
        // while the pitch fell 31% and the leading ratio reached 0.99, which is
        // the text running into itself that he reported.
        printPitch ?? (height - fixed - 12) / printLines;
    double size = base.fontSize ?? pitch / 1.35;
    if (printPitch == null) {
      // The glyph fits the line, not the other way round. 1.35 is the print's
      // own floor of leading over glyph size; a face that would cross it is
      // brought down until it does not.
      size = math.min(size, pitch / 1.35);
      // If the print's fifteen lines do not fit the width at this face, they
      // wrap into more than fifteen, and the page no longer ends where the
      // print ends. The face comes down until the page's own lines are the
      // print's lines.
      if (lines > printLines) size = size * (printLines / lines);
    }
    // The page's own height: what the bands and basmalas take, the fifteen
    // lines at the print's pitch, and the hair of paper the print leaves under
    // the last line. The page is this tall on every phone, and it is centred
    // in the frame rather than stretched to it.
    if (iqraPrintFill) {
      // ignore: avoid_print
      print('iqra_VALS step=${Settings.instance.mushafStep} '
          'baseSize=${(base.fontSize ?? -1).toStringAsFixed(2)} '
          'resolvedSize=${size.toStringAsFixed(2)} '
          'pitch=${pitch.toStringAsFixed(2)} '
          'lines=${lines.toStringAsFixed(2)} '
          'printLines=$printLines '
          'fixed=${fixed.toStringAsFixed(1)} '
          'height=${height.toStringAsFixed(1)} '
          'width=${width.toStringAsFixed(1)} '
          'ratio=${(pitch / size).toStringAsFixed(3)}');
    }
    // The page's height follows its own lines, so a face that wraps into more
    // of them makes a taller page that scrolls, rather than a squeezed one.
    final double needed = fixed + lines * pitch + 12;
    final TextStyle printStyle = base.copyWith(
      fontSize: size,
      height: size <= 0 ? 1.9 : pitch / size,
    );
    return MushafPageLayout(
      printStyle,
      0,
      box: height,
      overflow: needed > height,
      overflowBy: math.max(0, needed - height),
      fill: (needed / height).clamp(0.0, 1.0),
      topGap: 0,
      gapAfterBand: false,
      lines: printLines.toDouble(),
      capacity: printLines,
      needed: needed,
    );
  }
  // Two bounds, both from the print. The upper bound is what keeps a short page
  // short, as the print's own page 2 is: a page with few lines is not stretched
  // until its words float apart, it simply ends early. The lower bound is the
  // legibility floor: a page whose own line count needs tighter leading than
  // this is set too tight to read at this size, and that page decides the size.
  final double natural = lines <= 0 ? nominal : usable / lines;
  // Below the floor the page cannot be set legibly at this size; above the
  // ceiling it would be inflated rather than filled. Between the two it fills.
  final bool cramped = natural < kMushafMinPitchRatio * size;
  // The page is set at the print's own rhythm: one face and one leading for
  // every page. A short page keeps its own length and leaves paper under it -
  // that is the print's composition, and the owner's decision on 29 December
  // is that the paper fills the screen while the face stays the printed one
  // («مش معنى إني طلبت الصفحة تبقى على كامل الشاشة يبقى الخط يكبر أوي كده ...
  // أنا طلب الخلفية بس»). Nothing here grows the face or spreads the lines.
  double pitch = fixedPitch ??
      (cramped
          ? kMushafMinPitchRatio * size
          : math.min(
              natural,
              (lines >= 15 ? kMushafFillPitchRatio : kMushafMaxPitchRatio) *
                  size));
  // A page that draws more lines than the print's fifteen takes a tighter
  // pitch rather than running under the recitation card. The page number is
  // the print's and never changes; only the leading gives way, and only on the
  // pages that need it (owner, 29 December: «صغّر الإيقاع شوية في الصفحات
  // اللي فيها ١٦ سطر ... ومتعيدش ترقيم المصحف»).
  // No tightening for a page that wraps into more than fifteen lines. This
  // capped the pitch at box/lines, so a bigger face squeezed the leading
  // instead of making a taller page: measured, the type grew 49% across the
  // size steps while the pitch fell 31% and the leading ratio reached 0.99.
  // The page grows and scrolls; the spacing never gives way.
  final double faceSize = size;
  final double pageLines = lines;
  final double ratio = faceSize <= 0 ? 0 : pitch / faceSize;
  final TextStyle style = base.copyWith(fontSize: faceSize, height: ratio);
  final int capacity = pitch <= 0 ? 0 : ((height - fixed) / pitch).floor();
  // A page is legible while its leading stays at or above the floor the owner
  // set: a pitch under 1.5 x the glyph is cramped, and a page that cannot reach
  // it at this size is the page that decides the size for the whole mushaf.
  final double used = fixed + pageLines * pitch;
  final bool overflow = fixedPitch != null ? used > height : cramped;
  // How far the page overruns the box when it is held at the legibility floor.
  // The old expression read 0 for every cramped page - it compared the natural
  // pitch against the floored one, which is always the tighter - so a page that
  // could not be set legibly never took the scroll path and was simply set
  // below the floor instead. Page 591 is that page: 16 lines where 15 fit at
  // the floor.
  final double overBy = fixedPitch != null
      ? math.max(0, (fixed + pageLines * pitch) - height)
      : (cramped ? (fixed + pageLines * pitch) - height : 0);
  // A short page's block does not start at the top line. The print puts the
  // band at 34.8% of the page and lets the block follow it, because the space
  // above the band carries its ornament; with our frame that space is paper.
  // The alternative is to keep the band at the top and centre the block in the
  // space below it. Either way the body grid is untouched: only a page whose
  // surah ends on it can be short, and only pages 1 and 2 are.
  double topGap = 0;
  bool gapAfterBand = false;
  if (placement != ShortPagePlacement.top) {
    final double bandH =
        sections.where((MushafSection s) => s.showBand).length * SurahBand.extent;
    final double blockH = (fixed - bandH) + lines * pitch;
    if (placement == ShortPagePlacement.centreAll) {
      topGap = math.max(0, (height - (fixed + lines * pitch)) / 2);
    } else if (placement == ShortPagePlacement.centreBelowBand) {
      topGap = math.max(0, (height - bandH - blockH) / 2);
      gapAfterBand = true;
    } else {
      topGap = math.max(0, height * 0.348);
    }
  }
  if (iqraPrintFill) {
    // ignore: avoid_print
    print('iqra_LIVE step=${Settings.instance.mushafStep} '
        'faceSize=${faceSize.toStringAsFixed(2)} '
        'pitch=${pitch.toStringAsFixed(2)} '
        'ratio=${ratio.toStringAsFixed(3)} '
        'pageLines=${pageLines.toStringAsFixed(2)} '
        'capacity=$capacity '
        'topGap=${topGap.toStringAsFixed(1)} '
        'used=${used.toStringAsFixed(1)} '
        'height=${height.toStringAsFixed(1)} '
        'width=${width.toStringAsFixed(1)}');
  }
  return MushafPageLayout(style, 0,
      box: height,
      overflow: overflow,
      overflowBy: overBy > 0 ? overBy : 0,
      fill: (used / height).clamp(0.0, 1.0),
      topGap: topGap,
      gapAfterBand: gapAfterBand,
      lines: pageLines,
      capacity: capacity);
}

/// One surah's run on a page, as data: everything the page both draws and
/// measures, so the fit and the render can never disagree.
class MushafSection {
  MushafSection({
    required this.name,
    required this.surah,
    required this.bismillah,
    this.meta,
    required this.spans,
    required this.placeholders,
    this.showBand = true,
  });
  final String name;

  /// The surah this run belongs to, so the basmala line can be told apart from
  /// the ayahs when the recitation is on the basmala itself.
  final int surah;

  /// False when this run continues a surah that began on an earlier page: the
  /// band and the basmala are drawn once, at the surah's first ayah.
  final bool showBand;
  final String? meta;
  final String? bismillah;

  /// Set when the basmala IS an ayah of this surah (al-Fatiha): the line is
  /// drawn on its own, centred, with that ayah's own marker on it, and the
  /// ayah is left out of the run below so it is never drawn twice.

  final List<InlineSpan> spans;
  final List<PlaceholderDimensions> placeholders;

  /// Character range of the ayah the recitation is on, inside this section's
  /// own text, so the highlight can be painted per line. Null when this
  /// section does not hold it.
  int? litStart;
  int? litEnd;

  /// Where each ayah sits inside this section's own text. A tap is resolved
  /// against these, not against a guess from the tap's height: dividing the
  /// block by the number of ayahs picked the wrong ayah on every page whose
  /// ayahs are not one line each, which is most of them.
  final List<AyahHit> hits = <AyahHit>[];
}

/// One ayah's character range inside a section's plain text.
class AyahHit {
  const AyahHit(this.start, this.end, this.surah, this.ayah);
  final int start;
  final int end;
  final int surah;
  final int ayah;
}

/// Which ayah a character offset belongs to. A tap in the gap between two
/// ayahs belongs to the nearer one. Kept pure so it can be tested without a
/// widget tree, since the reader's frame tests cannot run on this box.
/// The ayah number as Arabic-Indic digits, always: the medallion is drawn by
/// the mushaf face for U+0660-U+0669, so a Latin-digit setting must not reach
/// the page's own numbering.
String _arabicIndic(int n) {
  final String d = n.toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < d.length; i++) {
    b.writeCharCode(0x0660 + (d.codeUnitAt(i) - 0x30));
  }
  return b.toString();
}

AyahHit? ayahHitAt(List<AyahHit> hits, int offset) {
  if (hits.isEmpty) return null;
  for (final AyahHit h in hits) {
    if (offset >= h.start && offset < h.end) return h;
  }
  AyahHit? best;
  int bestD = 1 << 30;
  for (final AyahHit h in hits) {
    final int d = offset < h.start ? h.start - offset : offset - h.end;
    if (d < bestD) {
      bestD = d;
      best = h;
    }
  }
  return best;
}

/// Split a page's ayahs into one section per surah: its band, its basmala
/// header (only when the basmala is not itself the first ayah - the rule
/// belongs to the data, not to the surah number) and its continuous text with
/// a marker per ayah.
List<MushafSection> mushafSections({
  required List<Ayah> ayahs,
  required IqraPageTone tone,
  required bool showNumbers,
  required String Function(int) numeral,
  required bool Function(int surah, int ayah) hasNote,
  required String Function(int surah) surahName,
  String Function(int surah, int juz)? surahMeta,
  void Function(Ayah ayah)? onAyahTap,
  int? highlightSurah,
  int? highlightAyah,
  Color? highlightColor,
  /// Size the ayah medallion is set at. The mushaf face draws U+0660-U+0669 as
  /// the print's own ornament, and the print sets that ornament at 25.8 dp on
  /// our 38 dp pitch - 2.4x the text size, which is 0.68 of the pitch. The
  /// font draws it at 0.6 of the em, so at the text size it comes out at two
  /// fifths of the book's; the span is scaled up to put it back where the
  /// print has it, and the page's strut is forced, so the leading does not move.
  double? markerSize,
}) {
  final bySurah = <int, List<Ayah>>{};
  for (final a in ayahs) {
    (bySurah[a.surah] ??= <Ayah>[]).add(a);
  }
  final out = <MushafSection>[];
  for (final entry in bySurah.entries) {
    final list = entry.value;
    // The surah's own beginning: ayah 1. A run that starts mid-surah gets no
    // band and no basmala, however the page break fell.
    final bool begins = list.first.ayah == 1;
    // al-Fatiha is the one surah whose first ayah IS the basmala. There the
    // header line would print it twice, and the owner's instruction is that it
    // belongs beside the ayat, not above them: so the header basmala is
    // suppressed and ayah 1 keeps its place in the run, with its own marker.
    final String? openingBasmala = begins ? list.first.bismillahText : null;
    final bool firstAyahIsBasmala = openingBasmala != null &&
        entry.key == 1 &&
        _bare(list.first.text) == _bare(openingBasmala);
    final bismillah = firstAyahIsBasmala ? null : openingBasmala;
    final spans = <InlineSpan>[];
    final placeholders = <PlaceholderDimensions>[];
    var offset = 0;
    int? litStart;
    int? litEnd;
    final hits = <AyahHit>[];
    final rosettes = <int>[];
    for (final a in list) {
      // al-Fatiha's basmala is ayah 1: it is drawn in the run, in its place,
      // and not again above the ayat.
      final int ayahStart = offset;
      // The ayah the recitation is on: a tint behind its own words, in the
      // same text run, so the page does not reflow when the highlight moves.
      final bool lit = highlightSurah == a.surah &&
          highlightAyah == a.ayah &&
          highlightColor != null;
      if (lit) litStart = offset;
      // No space after the ayah's words: the medallion that follows must be
      // contiguous with the last word, so there is no break opportunity between
      // them and the number can never be left alone on the next line. A space
      // here was the defect - measured on 25 Dec 2026, a marker on 75 of the
      // 604 pages sat at the start of a line by itself, and the space was the
      // break it used. The separation from the next ayah is the space AFTER the
      // marker, and the ring's own margin does the rest.
      final String drawn = mushafDrawn(a.text);
      spans.add(TextSpan(text: drawn));
      offset += drawn.length;
      // The highlight covers the ayah's words AND its medallion. The old rule
      // stopped at the last letter, on the reasoning that the circled number is
      // punctuation of the page - and he saw exactly what that produces: «التظليل
      // مش بيغطي الآية كلها», the highlight does not cover the whole ayah. In
      // the print the medallion IS the ayah's end mark, and it is drawn by the
      // same face in the same run, so it is inside the band. litEnd is set after
      // the medallion is appended, below.
      if (hasNote(a.surah, a.ayah)) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s1),
            child: Icon(Icons.edit_note, size: 14, color: tone.marker),
          ),
        ));
        placeholders.add(const PlaceholderDimensions(
            size: Size(18, 18), alignment: PlaceholderAlignment.middle));
        offset += 1;
      }
      if (showNumbers) {
        // The number as TEXT in the mushaf face, not a widget.
        //
        // UthmanicHafs draws U+0660-U+0669 as the print's own ayah medallion -
        // crown, petals, inner ring, number inside - so the ornament is the
        // book's rather than our approximation of it, and ٢٨٦ fits its ring
        // because the Complex drew it to fit. It also binds to the word it
        // follows, which is what a widget could never do: a placeholder is its
        // own break opportunity, so the rosette could strand on a line by
        // itself. A non-breaking space is enough here, and it works on text.
        final String label = _arabicIndic(a.ayah);
        // No space before the medallion: the ornament's own advance is its ink,
        // so a space would be the only gap and would also be a break
        // opportunity. Contiguous with the last word it cannot break away at
        // all, and the medallion's own ring gives the separation.
        // The medallion is the print's own gold. The owner picked it off a
        // three-way strip at real size: on the night page the gold is calmer
        // than the terracotta and reads as gold, and on paper and sand the
        // darker gold keeps its contrast (5.55:1 paper, 4.72:1 sand, 8.19:1
        // night, measured). Gold lives here and on the khatma bar, nowhere
        // else; the surah header's rule stays the tone's marker colour.
        spans.add(TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: IqraFonts.mushaf,
            color: IqraPageColors.goldFor(tone.page),
            fontSize: markerSize,
            height: 1.0,
          ),
        ));
        offset += label.length;
      }
      // The ayah ends with its medallion, so the band ends there too. The space
      // that separates this ayah from the next is not part of either.
      if (lit) litEnd = offset;
      spans.add(const TextSpan(text: ' '));
      offset += 1;
      hits.add(AyahHit(ayahStart, offset, a.surah, a.ayah));
    }
    out.add(MushafSection(
      // The band and the basmala are the surah's, not the page's: they are
      // drawn only where the surah's own first ayah sits.
      showBand: begins,
      name: surahName(entry.key),
      surah: entry.key,
      meta: surahMeta == null ? null : surahMeta(entry.key, list.first.juz),
      bismillah: bismillah,
      spans: spans,
      placeholders: placeholders,
    )
      ..litStart = litStart
      ..litEnd = litEnd
      ..hits.addAll(hits));
  }
  return out;
}

/// The small Qur'anic signs the page is drawn without: the round zero (U+06DF),
/// the small high signs (U+06E0-U+06E2, U+06E5, U+06E6), the small waqf marks
/// and the U+08D3-U+08FF group. The bundled face draws U+06DF as a solid black
/// dot the size of a letter, so a page of البقرة came out peppered with dots
/// (owner, 29 December: «مفيش دايرة سودا في أي صفحة»). The database keeps the
/// text as it is; only the drawn copy drops them.
String mushafDrawn(String text) {
  final StringBuffer out = StringBuffer();
  for (final int rune in text.runes) {
    final bool dropped = rune == 0x06DF ||
        rune == 0x06E0 ||
        rune == 0x06E1 ||
        rune == 0x06E2 ||
        rune == 0x06E5 ||
        rune == 0x06E6 ||
        rune == 0x06E9 ||
        (rune >= 0x08D3 && rune <= 0x08FF);
    if (!dropped) out.writeCharCode(rune);
  }
  return out.toString();
}

/// One forced strut for the mushaf text: every line is exactly size x height,
/// so the height measured before the page is drawn is the height it draws. The
/// face's own box is 2.04 em, wider than any line here, and a forced strut is
/// what stops the first and last lines of a block from being measured one way
/// and laid out another.
StrutStyle mushafStrut(TextStyle style) => StrutStyle(
      fontFamily: IqraFonts.mushaf,
      fontSize: style.fontSize,
      height: style.height,
      forceStrutHeight: true,
    );

/// Height the page's content needs at this style, measured with the same spans
/// the page draws, so the fit is the layout's own answer.
@visibleForTesting
double mushafPageHeight(
    List<MushafSection> sections, TextStyle style, double width, TextScaler scaler,
    {double? bandExtent}) {
  final double size = style.fontSize ?? IqraMushafType.mushafFit.size;
  var total = 0.0;
  for (final MushafSection sec in sections) {
    if (sec.showBand) total += bandExtent ?? SurahBand.extent;
    if (sec.bismillah != null) {
      final TextStyle bis = style.copyWith(fontSize: size - 1);
      final TextPainter bp = TextPainter(
        text: TextSpan(text: sec.bismillah, style: bis),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        strutStyle: mushafStrut(bis),
        textHeightBehavior: const TextHeightBehavior(),
      )..layout(maxWidth: width);
      total += 12 + bp.height;
      bp.dispose();
    }
    final TextPainter tp = TextPainter(
      text: TextSpan(children: sec.spans, style: style),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      textScaler: scaler,
      strutStyle: mushafStrut(style),
      textHeightBehavior: const TextHeightBehavior(),
    );
    tp.setPlaceholderDimensions(sec.placeholders);
    tp.layout(maxWidth: width);
    total += tp.height;
    tp.dispose();
  }
  return total;
}

/// The surah header, built from the reference the owner sent: not a box.
///
/// Three elements and a rule, top to bottom:
///   * a hairline rule spanning the content width, interrupted at the centre by
///     a small diamond;
///   * the surah name centred beneath it, large, in the scripture face;
///   * a metadata line under the name - مكية / مدنية, the ayah count, the juz.
///
/// The structure is the reference's; the styling is Iqra's own. The name is ink,
/// the rule and the diamond are the terracotta rubric colour, the metadata line
/// is secondary ink. No frame, no corner detail, no wash, no flanking ornament.
/// How an ayah number is set: the face the digit is drawn in, and whether the
/// marker is the old thin ring or a filled mushaf rosette.
///
/// The digit used to come from the interface face, which is why it read as a UI
/// label; the mushaf's own numbers belong to a text face. Both parts are
/// switchable so the choices can be rendered on the real page and judged there.
class AyahMarkerStyle {
  AyahMarkerStyle._();

  /// The face the page number and the surah metadata line use. The mushaf face
  /// draws every digit as a ringed medallion, so interface numerals - «صفحة
  /// ٥٩١», «٧ آيات» - are set in the interface face instead.
  static String numeralFont = IqraFonts.ui;
}


/// The recitation mark's colour: the page tone's own warm marker laid on the
/// page's own paper, so the mark belongs to the page rather than to a
/// highlighter.
///
/// It used to be mixed from the theme's primary, which is a cool navy in the
/// light theme and a lavender in the dark one. On a cream page that produced
/// the only cool colour on the screen, reading as a selection box from another
/// app rather than a mark on this one. The marker is the same warm ink the page
/// already uses for its medallions and rules, so the mark is a member of the
/// page's palette instead of a visitor.
///
/// The alpha is not carried over from the navy mix. Warm ink on warm paper has
/// less separation than cool on warm, so the same alpha came out softer; these
/// values are set to match how far the navy mix stood off the page, measured as
/// CIE76 ΔE against the page colour: paper 16.5 vs the old 15.8, sand 16.5 vs
/// 15.7, night 26.4 vs 24.9, and the WCAG contrast ratio matches too (1.44
/// light, 1.73 night). The owner asked for this mark to be darker than it was,
/// so it must not come back weaker than the version he approved.
///
/// One opaque colour, not a translucent one painted per line: a translucent
/// wash compounds wherever two shapes overlap, and the overlaps sit exactly on
/// the line boundaries, which drew five darker stripes across a six-line ayah.
/// The alpha is the lightest that still reads as a mark on paper while leaving
/// the harakat the darkest thing on the page; on the night page the same warm
/// marker is lighter than its paper, so it lifts instead of darkening.
Color highlightWash(BuildContext context, IqraPageTone tone) {
  final bool night = tone.page.computeLuminance() < 0.2;
  final Color warm = tone.marker;
  // Deepened on 28 December: at 12% the ayah being recited was too faint to
  // find on the page - he circled it in the installed build and asked for it
  // darker. The alphas above still read as a wash under the glyphs rather than
  // a selection highlight, and the ink keeps its contrast in both tones.
  return Color.alphaBlend(warm.withOpacity(night ? 0.30 : 0.24), tone.page);
}

/// Paints the recitation mark behind the ayah being recited.
///
/// A TextSpan background is a hard-edged rectangle per line, which reads as a
/// text selection. This paints instead: the same spans are laid out at the same
/// width and style, the boxes the ayah's own words occupy are read back, and
/// each line of the ayah gets a rounded shape with room around the words.
///
/// The shapes are one path filled once, not one shape painted per line: a
/// translucent wash painted per line compounds wherever two lines overlap, and
/// those overlaps sit exactly on the line boundaries. Filling the union once
/// cannot double, and because each line keeps its own extent the mark never
/// runs into the words of the ayah before or after it.
/// One ayah's mark, laid out: the rects that will be drawn, the line boxes
/// they belong to, and the column they live in.
class AyahMarkLayout {
  const AyahMarkLayout(this.rects, this.lineBoxes, this.column,
      [this.rosettes = const <Rect>[]]);

  /// The shapes the canvas receives, one per line the ayah occupies.
  final List<Rect> rects;

  /// Every line box of the run, top to bottom, tiling without a seam.
  final List<Rect> lineBoxes;

  /// The page column, wider than the text box by the marks' own overshoot.
  final Rect column;

  /// The ink boxes of every medallion in the run. The mark is cut around them
  /// when it is painted: an ornament is the page's punctuation, not a place
  /// for the wash, but the band it sits in is still one piece.
  final List<Rect> rosettes;

  /// The line box a rect belongs to, found by where the rect sits.
  Rect? lineBoxOf(Rect r) {
    final double mid = r.center.dy;
    for (final Rect b in lineBoxes) {
      if (mid >= b.top && mid <= b.bottom) return b;
    }
    return null;
  }
}

class AyahHighlightPainter extends CustomPainter {
  AyahHighlightPainter({
    required this.spans,
    required this.placeholders,
    required this.style,
    required this.start,
    required this.end,
    required this.wash,
    this.live,
    this.liveRosettes,
  });

  /// The ayah number's own boxes, from the same paragraph as [live]. The mark
  /// and the medallions are then measured in one space: a test that builds a
  /// second layout to find the medallions is comparing two spaces, and a
  /// disagreement between them says nothing about the mark.
  final List<Rect>? liveRosettes;

  /// The ayah's own boxes, read from the paragraph that is on screen. For a
  /// selection that runs over several lines these are line-level boxes, and a
  /// justified line the ayah fills is a full-width box: that is the mark, not
  /// an error. The painter's own layout of the same words was a second space,
  /// and a mark drawn in a second space lands off the words it belongs to.
  final List<Rect>? live;

  final List<InlineSpan> spans;
  final List<PlaceholderDimensions> placeholders;
  final TextStyle style;
  final int start;
  final int end;

  /// The mark's colour, already laid on the page's own paper by the caller.
  final Color wash;

  /// Where the ayah medallions sit in the plain text of [spans]: the mushaf
  /// face draws U+0660-U+0669 as the print's own rosette, so a run of those
  /// digits is a rosette and its first index is where a mark has to stop. The
  /// walk is the same one [computeMarkLayout] does over the same list, in one
  /// place, so the two cannot disagree about where a run begins.
  List<int> get rosettes {
    final List<int> out = <int>[];
    int at = 0;
    bool inRun = false;
    for (final InlineSpan sp in spans) {
      if (sp is! TextSpan) {
        // A placeholder is one code unit in the plain text.
        at += 1;
        inRun = false;
        continue;
      }
      final String text = sp.text ?? '';
      for (int i = 0; i < text.length; i++) {
        final int c = text.codeUnitAt(i);
        final bool digit = c >= 0x0660 && c <= 0x0669;
        if (digit && !inRun) out.add(at + i);
        inRun = digit;
      }
      at += text.length;
    }
    return out;
  }

  /// Room around the words, and the corner radius of the shape.
  ///
  /// The radius is a corner, not a shape: at 14 on a band this tall the mark
  /// read as an ellipse, and an ellipse cuts through the diacritics above and
  /// below the line - part of the harakat outside the mark, part of the mark
  /// covering empty space. 6 is IqraRadius.rXs, the app's own smallest corner,
  /// so the mark is a rectangle with rounded corners and the marks stay inside
  /// it.
  static const double padX = 11;
  static const double padY = 6;
  static const double radius = IqraRadius.rXs;

  /// The mark as the painter will draw it, together with the two boxes it has
  /// to obey.
  ///
  /// One layout produces all three - the rects, the line boxes, the column - so
  /// anything measuring the mark reads the same coordinates the canvas will.
  /// A test that lays the run out a second time is measuring two spaces, and a
  /// disagreement between them says nothing about the mark.
  AyahMarkLayout computeMarkLayout(Size size) {
    final Rect column = Rect.fromLTRB(-6, 0, size.width + 6, size.height);
    final List<Rect>? boxes = live;
    if (boxes != null && boxes.isNotEmpty) {
      // The paper's own edges: a box that hangs past the left edge of the
      // paragraph is cut at 0, never drawn on the sheet's edge.
      final List<Rect> cut = <Rect>[];
      for (final Rect b in boxes) {
        final double l = math.max(0, b.left);
        final double r = math.min(size.width, b.right);
        if (r > l) cut.add(Rect.fromLTRB(l, b.top, r, b.bottom));
      }
      return AyahMarkLayout(cut, cut, column);
    }
    if (size.width <= 0 || end <= start) {
      return AyahMarkLayout(const <Rect>[], const <Rect>[], column);
    }
    final TextPainter tp = TextPainter(
      text: TextSpan(children: spans, style: style),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      strutStyle: mushafStrut(style),
      textHeightBehavior: const TextHeightBehavior(),
    );
    tp.setPlaceholderDimensions(placeholders);
    tp.layout(maxWidth: size.width);

    // The lines the paragraph actually drew. Boxes are grouped by the line they
    // sit on, not by their own top edge: the medallion is drawn in the same
    // face at a smaller size, so its box differs from the words beside it by
    // fractions of a dp - keyed on the box's top it became a shape of its own,
    // an 11 dp bar standing beside the band, which is the «شريط رأسي» he
    // circled on 29 December, and the gap between the last word and the
    // rosette stayed dry.
    final List<LineMetrics> lineList = tp.computeLineMetrics();
    int bandOf(Rect r) {
      final double mid = r.center.dy;
      for (int i = 0; i < lineList.length; i++) {
        final LineMetrics lm = lineList[i];
        if (mid >= lm.baseline - lm.ascent && mid <= lm.baseline + lm.descent) {
          return i;
        }
      }
      if (lineList.isEmpty) return 0;
      return mid < lineList.first.baseline ? 0 : lineList.length - 1;
    }

    // The boxes of a wrapped ayah are merged by line before anything is drawn,
    // so one line never gets two overlapping shapes.
    final Map<int, Rect> perLine = <int, Rect>{};
    for (final TextBox box in tp.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
      boxHeightStyle: ui.BoxHeightStyle.tight,
    )) {
      final Rect r = Rect.fromLTRB(box.left, box.top, box.right, box.bottom);
      final int key = bandOf(r);
      final Rect? prev = perLine[key];
      perLine[key] = prev == null ? r : prev.expandToInclude(r);
    }
    // The rosette that ends an ayah, and the one that ended the ayah before
    // it, are the page's punctuation: the padding must never reach into them.
    // The nearest neighbour on each side that is not a space is measured - the
    // rosette is a placeholder, so it is found the same way a word is - and the
    // shape is cut back to it on whichever line it sits.
    final StringBuffer plain = StringBuffer();
    for (final InlineSpan sp in spans) {
      plain.write(sp is TextSpan ? (sp.text ?? '') : '\uFFFC');
    }
    final String text = plain.toString();
    Rect? boxAt(int i) {
      if (i < 0 || i >= text.length) return null;
      final List<TextBox> bs = tp.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
        boxHeightStyle: ui.BoxHeightStyle.tight,
      );
      if (bs.isEmpty) return null;
      return Rect.fromLTRB(
          bs.first.left, bs.first.top, bs.first.right, bs.first.bottom);
    }

    Rect? nearest(int from, int step) {
      for (int i = from, n = 0; n < 4; i += step, n++) {
        if (i < 0 || i >= text.length) return null;
        if (text[i].trim().isEmpty) continue;
        return boxAt(i);
      }
      return null;
    }

    // In this run the logical next character is drawn to the left, and the
    // logical previous one to the right.
    final Rect? next = nearest(end, 1);
    final Rect? prev = nearest(start - 1, -1);

    // The band each line owns: its line box, widened to the ink that sits on
    // it. The ink is the reason this is measured rather than assumed - Arabic
    // harakat run above the font's own box, so the first line's ink starts
    // 1.9 dp above the layout origin, and a mark clamped to the box would leave
    // those marks of the first line unwet on every page.
    //
    // The bands tile: each line's box, first line's ink on top, last line's ink
    // at the bottom. A mark may fill its band - the gap between two lines is
    // the mark's, and a mark that stopped at the letters would sit under the
    // harakat - but it may not reach the next line's letters.
    final List<Rect> bands = <Rect>[];
    for (final LineMetrics lm in tp.computeLineMetrics()) {
      final double lead = math.max(0, lm.height - lm.ascent - lm.descent);
      bands.add(Rect.fromLTRB(0, lm.baseline - lm.ascent - lead / 2, size.width,
          lm.baseline + lm.descent + lead / 2));
    }
    if (bands.isNotEmpty) {
      // Only the two outer edges are widened to the ink: the first line's
      // harakat sit above its own box, the last line's descenders below it, and
      // there is no neighbouring line at those two edges to protect. Every
      // boundary between two lines stays at the line box edge, which sits in
      // the gap between their ink - so a mark never reaches the next line's
      // letters, and two marks still meet with no seam.
      double? firstTop;
      double? lastBottom;
      for (final TextBox b in tp.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
        boxHeightStyle: ui.BoxHeightStyle.tight,
      )) {
        final double mid = (b.top + b.bottom) / 2;
        if (mid >= bands.first.top && mid <= bands.first.bottom) {
          firstTop = firstTop == null ? b.top : math.min(firstTop, b.top);
        }
        if (mid >= bands.last.top && mid <= bands.last.bottom) {
          lastBottom = lastBottom == null ? b.bottom : math.max(lastBottom, b.bottom);
        }
      }
      if (firstTop != null) {
        bands[0] = Rect.fromLTRB(bands[0].left, firstTop, bands[0].right, bands[0].bottom);
      }
      if (lastBottom != null) {
        bands[bands.length - 1] = Rect.fromLTRB(bands[bands.length - 1].left,
            bands[bands.length - 1].top, bands[bands.length - 1].right, lastBottom);
      }
    }
    Rect? bandFor(Rect line) {
      final double mid = (line.top + line.bottom) / 2;
      for (final Rect b in bands) {
        if (mid >= b.top && mid <= b.bottom) return b;
      }
      return null;
    }

    // Equal air above and below the words. The shape may reach the words
    // themselves at the edges: a line that fills the column has no room for
    // padding on either side, and clamping the mark inside the column clipped
    // the first and last words of exactly those lines. A few dp of overshoot is
    // allowed because Arabic glyph boxes run past their layout box by their own
    // side bearings - the mark has to cover the ink, not the box.
    final List<Rect> out = <Rect>[];
    for (final Rect line in perLine.values) {
      // Inside the text box, not inside the column's overshoot. The canvas is
      // the text box, so a shape clamped to the wider column was painted past
      // its own edge and clipped there - which is why a band that ran to the
      // margin came out square at that end while its other end was oval, his
      // «في اوله مكعب واخره بيضاوي». Kept inside the box, the radius is drawn at
      // both ends of every segment. padX is 11 and the radius 10, so the words
      // at the edge keep their coverage.
      double left = (line.left - padX).clamp(0.0, size.width);
      double right = (line.right + padX).clamp(0.0, size.width);
      // A neighbour counts only when its own centre sits inside this shape's
      // vertical span. The old test compared against the line box, which is
      // taller than the shape: on the line where a wrapped ayah begins, the
      // medallion that ends it sits on the NEXT line but still overlapped that
      // box, so its edge was taken as this shape's edge and the rect came out
      // inverted - left 145.7, right 41.2 - and the band was painted over the
      // previous ayah's last words. Measured on page 499, ayah 3.
      final double shapeTop = (line.top - padY);
      final double shapeBottom = (line.bottom + padY);
      bool shares(Rect r) => r.center.dy >= shapeTop && r.center.dy <= shapeBottom;
      // Touching, never overlapping: the shape stops exactly at the
      // neighbour's own box edge, so the words keep their full coverage and
      // the rosette keeps its outline.
      if (next != null && shares(next) && next.right > left && next.right < right) {
        left = next.right;
      }
      if (prev != null && shares(prev) && prev.left < right && prev.left > left) {
        right = prev.left;
      }
      // Vertically the shape is clamped to the band of the line it belongs to.
      // The column's own top and bottom edges are layout edges, not ink edges -
      // the first line's harakat sit above the layout top - so the band is what
      // keeps a mark on its line, and the column keeps it inside the page
      // sideways. A mark never paints outside its column or outside its line.
      final Rect? band = bandFor(line);
      final double top = band == null ? column.top : band.top;
      final double bottom = band == null ? column.bottom : band.bottom;
      if (bottom <= top) continue;
      out.add(Rect.fromLTRB(
        left,
        (line.top - padY).clamp(top, bottom),
        right,
        (line.bottom + padY).clamp(top, bottom),
      ));
    }

    // The page's rosettes are punctuation, and the mark must never cover one -
    // not this ayah's, not a neighbour's. The padding above and below a line
    // can reach into the next line's band, so every rosette in the run is
    // measured and any shape that touches one is cut back: vertically when the
    // rosette is on another line, sideways when it shares the line.
    final List<Rect> rosetteBoxes = <Rect>[];
    // The medallion is the mushaf face's own glyph for U+0660-U+0669, not a
    // placeholder, so the run of digits is what gets measured: reading
    // placeholders here found none on any page, and every shape was free to
    // run through a rosette.
    for (final int at in rosettes) {
      var end = at;
      while (end < text.length &&
          text.codeUnitAt(end) >= 0x0660 &&
          text.codeUnitAt(end) <= 0x0669) {
        end++;
      }
      if (end == at) continue;
      for (final TextBox b in tp.getBoxesForSelection(
        TextSelection(baseOffset: at, extentOffset: end),
        boxHeightStyle: ui.BoxHeightStyle.tight,
      )) {
        rosetteBoxes.add(Rect.fromLTRB(b.left, b.top, b.right, b.bottom));
      }
    }
    for (int i = 0; i < out.length; i++) {
      Rect r = out[i];
      for (final Rect rb in rosetteBoxes) {
        if (!r.overlaps(rb)) continue;
        // Cut back to the rosette's edge, but never past the shape's own far
        // edge: a cut that would invert the rect means the rosette sits on
        // another line and the line clamp has already kept the shape off it.
        // Same line or a neighbouring one is decided by how much of the
        // rosette's height the shape actually shares, not by comparing two
        // centres: the boxes differ by fractions of a dp and a centre test
        // sent same-line rosettes down the vertical branch, which left the
        // band's edge running through the marker.
        final double shared = math.min(r.bottom, rb.bottom) - math.max(r.top, rb.top);
        final bool sameLine = shared > rb.height * 0.4;
        if (!sameLine && rb.center.dy < r.center.dy) {
          r = Rect.fromLTRB(r.left, math.min(rb.bottom, r.bottom), r.right, r.bottom);
        } else if (!sameLine && rb.center.dy > r.center.dy) {
          r = Rect.fromLTRB(r.left, r.top, r.right, math.max(rb.top, r.top));
        } else if (rb.center.dx < r.center.dx) {
          r = Rect.fromLTRB(math.min(rb.right, r.right), r.top, r.right, r.bottom);
        } else {
          r = Rect.fromLTRB(r.left, r.top, math.max(rb.left, r.left), r.bottom);
        }
      }
      out[i] = r;
    }
    tp.dispose();
    return AyahMarkLayout(List<Rect>.unmodifiable(out),
        List<Rect>.unmodifiable(bands), column);
  }

  /// The rects the mark is drawn from, one per line the ayah occupies.
  ///
  /// Public so a test can measure them against the text instead of trusting a
  /// frame: the mark is only right if it covers the ayah's first word to its
  /// last and stops before the next ayah's words.
  /// Mark layouts already worked out, keyed by everything the answer depends
  /// on: the spans' identity, the ayah range, the box and the face.
  ///
  /// `paint()` used to lay the ayah's text out from scratch every time the
  /// layer repainted - a full TextPainter layout inside the paint phase, which
  /// is the one place it must never happen. The answer only changes when one of
  /// these changes, so it is computed once and read.
  static final Map<String, AyahMarkLayout> _markCache =
      <String, AyahMarkLayout>{};

  String _markKey(Size size) => '${identityHashCode(spans)}|$start|$end|'
      '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(1)}|'
      '${style.fontSize}|${style.height}';

  List<Rect> markRects(Size size) {
    final String key = _markKey(size);
    final AyahMarkLayout? hit = _markCache[key];
    if (hit != null) return hit.rects;
    final AyahMarkLayout made = computeMarkLayout(size);
    if (_markCache.length >= 8) _markCache.clear();
    _markCache[key] = made;
    return made.rects;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final List<Rect> rects = markRects(size);
    if (rects.isEmpty) return;
    // One band, not a stack of lozenges. Only the ayah's own two ends are
    // rounded; where the mark continues onto the next line the corners are
    // square, so a three-line ayah reads as one shape that bends rather than
    // as three pills. The owner saw the difference on the phone: the mark
    // looked rounded at both ends on a one-line ayah and square at the start on
    // a wrapped one, which is the same shape described twice.
    final Path path = Path();
    final Radius round = Radius.circular(radius);
    const Radius square = Radius.zero;
    for (int i = 0; i < rects.length; i++) {
      final bool first = i == 0;
      final bool last = i == rects.length - 1;
      path.addRRect(RRect.fromRectAndCorners(
        rects[i],
        topLeft: first ? round : square,
        topRight: first ? round : square,
        bottomLeft: last ? round : square,
        bottomRight: last ? round : square,
      ));
    }
    // One fill for the whole ayah: a second pass over an overlapping edge is
    // how a translucent mark turns into a stripe.
    canvas.drawPath(path, Paint()..color = wash);
  }

  @override
  bool shouldRepaint(covariant AyahHighlightPainter old) =>
      old.start != start ||
      old.end != end ||
      old.wash != wash ||
      old.style != style ||
      !identical(old.spans, spans) ||
      old.live != live ||
      old.liveRosettes != liveRosettes;
}

/// A page of the mushaf, kept as pixels: the image and what it is an image of.

/// One page of the mushaf, as the pager shows it: the page frame, that page's
/// own ayahs, the surah header and the recitation highlight. The reader turns
/// these left and right; each frame loads only its own page.
class _PageFrame extends StatefulWidget {
  const _PageFrame({
    super.key,
    required this.page,
    required this.highlightSurah,
    required this.highlightAyah,
    required this.onAyahTap,
    required this.onLoaded,
    this.onLineEdges,
    this.onOverflow,
    this.current = true,
    this.topClearance = 0,
    this.bottomClearance = 0,
    this.onBox,
    this.onFaceSettled,
    this.onScrollController,
    this.isTurning,
    this.probe = false,
  });

  /// Called once, by the probe, when the default face for this box is settled,
  /// so the pages that were drawn before it can be drawn again at it.
  final VoidCallback? onFaceSettled;

  /// The true box this page's words were given, reported once per layout so the
  /// reader can measure the default face offstage at exactly that box.
  final void Function(double width, double height)? onBox;

  /// True for the offstage frame that measures the default face. It is never
  /// seen, and it is the only frame allowed to move the size while it works.
  final bool probe;

  /// Hands the page's own scroll position up, for the ⇅ control in the bar.
  final void Function(ScrollController? controller)? onScrollController;

  /// True while a page turn is in flight. The prewarm must never measure a page
  /// on a frame the finger is moving: it waits for the turn to end instead.
  final bool Function()? isTurning;

  /// The room the reader's top bar takes at the head of the page.
  final double topClearance;

  /// The room the recitation strip takes at the foot of the page. It comes off
  /// the viewport, not the paper, so a dense page can scroll its last line
  /// clear of the strip.
  final double bottomClearance;
  final int page;
  final int? highlightSurah;
  final int? highlightAyah;
  final void Function(BuildContext context, Ayah ayah) onAyahTap;
  final void Function(int page, List<Ayah> ayahs) onLoaded;

  /// True for the page he is reading. That one stays live; the others are
  /// photographed so a turn does not have to lay them out.
  final bool current;




  /// Where each line of this page ends, in global coordinates, top to bottom.
  /// The chrome uses them to end its opaque edge in a gap between two lines
  /// instead of across one.

  /// Where each line of this page ends, in global coordinates, top to bottom.
  /// The chrome uses them to end its opaque edge in a gap between two lines
  /// instead of across one.
  final void Function(int page, List<double> edges)? onLineEdges;

  /// Reports whether this page needs to scroll at the current size, so the
  /// reader can mark it. Only the page on screen is believed.
  final void Function(int page, bool overflow)? onOverflow;

  @override
  State<_PageFrame> createState() => _PageFrameState();
}

class _PageFrameState extends State<_PageFrame> {
  /// This page's own scroll position. One controller per frame, so a turn can
  /// never leave two views attached to one controller.
  final ScrollController _scroll = ScrollController();
  bool _scrollReported = false;

  @override
  void dispose() {
    // The prewarm is a timer, and a frame that is gone must not leave one
    // behind: it fired into a disposed state and, in a test, outlived the
    // widget as a pending timer. The comment above it promised this; the code
    // did not do it.
    _warmTimer?.cancel();
    _scroll.dispose();
    _raster?.dispose();
    _raster = null;
    super.dispose();
  }

  /// Takes the page's picture at its exact pixel size, once per layout.
  ///
  /// Exact, not stretched: the image is taken at the device's own ratio and
  /// drawn back with the same ratio, so a pixel of the picture is a pixel of
  /// the screen. The picture is what a turn shows, so it has to be the page,
  /// not an approximation of it - the previous attempt at a bitmap was
  /// stretched into the page's slot and the turn ended by snapping to a
  /// correctly laid out page, which is the pop he saw.
  void _captureRaster() {
    if (!mounted || !iqraTurnRaster) return;
    if (_cachedLayout == null) return;
    final BuildContext? ctx = _boundaryKey.currentContext;
    final RenderObject? ro = ctx?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    if (ro.debugNeedsPaint) {
      // The boundary has not painted yet on this frame: try on the next one.
      // Capped, so a page that never settles cannot queue callbacks forever.
      if (_rasterRetries++ < 8) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _captureRaster());
      }
      return;
    }
    _rasterRetries = 0;
    final Size size = ro.size;
    if (size.isEmpty) return;
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    final String key = '${widget.page}|${(_cachedLayout!.style.fontSize ?? 0).toStringAsFixed(2)}|'
        '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(1)}|'
        '${dpr.toStringAsFixed(2)}|${_ayahs.length}|${widget.highlightSurah}|'
        '${widget.highlightAyah}';
    if (key == _rasterKey) return;
    ro.toImage(pixelRatio: dpr).then((ui.Image image) {
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _raster?.dispose();
        _raster = image;
        _rasterKey = key;
        _rasterDpr = dpr;
      });
    });
  }

  /// Tells the reader which scroll position belongs to the page on screen.
  void _reportScrollController() {
    if (_scrollReported || !widget.current) return;
    _scrollReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onScrollController?.call(_scroll);
    });
  }
  List<Ayah> _ayahs = const [];
  bool _loading = true;
  String? _error;

  /// The page's own Column, so its height can be read once it is laid out.
  final GlobalKey _columnKey = GlobalKey();

  /// The page's real height against the box it was given, read after layout.
  ///
  /// The Column's children are laid out at their own natural heights even when
  /// the Column itself is squeezed, so their sum is what the page needs - which
  /// is the number the TextPainter prediction was coming out short of. A page
  /// over by no more than the absorbed pixels is not reported as scrolling.
  /// Measures the pages either side of this one while the reader's page is
  /// standing still, so neither direction of turn has to lay a page out on a
  /// frame the finger is moving in.
  ///
  /// Delayed rather than done at once: the page he is on must finish its own
  /// frame first, and a reader who is turning pages quickly should not queue
  /// up work he will never look at.
  void _warmNeighbours({
    required int page,
    required String layoutKey,
    required IqraPageTone tone,
    required TextStyle base,
    required double width,
    required double height,
    required TextScaler scaler,
    required ShortPagePlacement place,
    required double pitch,
    required double faceSize,
  }) {
    // Only the page on screen warms the pages either side. A frame that has
    // been built but is not being looked at has nothing to warm: it would be
    // measuring pages nobody is about to turn to, and leaving work behind it.
    if (!widget.current) return;
    _warmTimer?.cancel();
    // A turn in flight is not a moment to measure two more pages: that work
    // landed on the turn's own frames and is the heaviest thing the reader did
    // while the finger was moving. Wait for the page to settle instead.
    if (widget.isTurning?.call() ?? false) {
      _warmTimer = Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        _warmNeighbours(
          page: page,
          layoutKey: layoutKey,
          tone: tone,
          base: base,
          width: width,
          height: height,
          scaler: scaler,
          place: place,
          pitch: pitch,
          faceSize: faceSize,
        );
      });
      return;
    }
    _warmTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      for (final int p in <int>[page - 1, page + 1]) {
        if (p < 1 || p > MushafLayout.instance.count) continue;
        final String key = '$p|$layoutKey';
        if (iqraPageLayoutCache.containsKey(key)) continue;
        final List<Ayah> ayahs = MushafLayout.instance.ayahsOfPage(p);
        if (ayahs.isEmpty) continue;
        List<MushafSection> sectionsAt(TextStyle style) => mushafSections(
              ayahs: ayahs,
              tone: tone,
              showNumbers: true,
              numeral: Settings.instance.n,
              hasNote: Notes.instance.has,
              surahName: _surahNameOf,
              onAyahTap: (Ayah a) {},
              surahMeta: surahHeaderMeta,
              highlightSurah: widget.highlightSurah,
              highlightAyah: widget.highlightAyah,
              highlightColor: highlightWash(context, tone),
              markerSize: (style.fontSize ?? 17) * 1.15,
            );
        final ({MushafPageLayout layout, double scale, double face}) fit = iqraFitPage(
          sections: sectionsAt(base),
          sectionsAt: sectionsAt,
          base: base,
          width: width,
          height: height,
          scaler: scaler,
          place: p == 1 ? ShortPagePlacement.centreAll : ShortPagePlacement.top,
          pitch: pitch,
          faceSize: faceSize,
        );
        iqraRememberPageLayout(key, fit.layout);
      }
    });
  }

  bool _iqraPaintProbe = false;
  bool _faceAdjusted = false;
  bool _faceSettled = false;


  /// The prewarm of the pages either side, so it can be cancelled: a frame
  /// that is gone must not leave a timer behind it.
  Timer? _warmTimer;
  double? _cachedBestFace;

  /// The lit run's own paragraph, so the mark can be taken from the text that
  /// is actually on screen instead of from a second layout of it.
  final GlobalKey _litRunKey = GlobalKey();
  int _litStart = -1;
  int _litEnd = -1;
  bool _litProbed = false;
  List<Rect>? _litRects;
  List<Rect>? _litRosettes;
  double _lastFitWidth = 0;
  String? _lastSharedKey;
  void _measureRealFit(double box, void Function(int, bool)? report) {
    final RenderObject? ro = _columnKey.currentContext?.findRenderObject();
    if (ro is! RenderFlex) return;
    double needed = 0;
    RenderBox? child = ro.firstChild;
    while (child != null) {
      needed += child.size.height;
      child = ro.childAfter(child);
    }
    final bool scrolls = needed - box > kPageAbsorbDp;
    // Only the anchor page measures. The size is a function of the box, not of
    // the page: page 552 is the densest of the 604, so the face at which it
    // fills its paper is the face for the whole mushaf. Every other page reads
    // that number and never bisects, so a page turn cannot make the type
    // breathe. (The next step is to run this once offscreen, before the reader
    // sees a page at all - see the note on iqraDefaultFaceCache.)
    final String faceKey =
        '${_lastFitWidth.toStringAsFixed(1)}x${box.toStringAsFixed(1)}';
    // Settled means settled. This used to run on every rebuild of the reader,
    // and each improvement it found moved the type under his eyes: a bar
    // toggle, a page turn, a recitation tick - anything that rebuilt the reader
    // re-fitted the page and it shifted. Once a box has its face, nothing but a
    // change of box may move it again.
    if (Settings.instance.mushafStep == 0 &&
        widget.probe &&
        mounted &&
        iqraDefaultFaceCache[faceKey] == null) {
      final double? painted = _cachedLayout?.style.fontSize;
      if (painted != null) {
        final String key = faceKey;
        final double target = box - kMushafFitMargin;
        // Bisection on the painted height, not on a model of it. The height is
        // a step function of the face - a line either wraps or it does not -
        // so the face is bracketed between the largest that fitted and the
        // smallest that overflowed, and the bracket halves each frame until it
        // is a tenth of a point wide. The answer is kept per box, so this
        // happens once per screen size and never again.
        double lo = iqraFaceLo[key] ?? 11.0;
        double hi = iqraFaceHi[key] ?? kMushafFitFace;
        if (needed > target) {
          if (painted < hi) hi = painted;
        } else {
          if (painted > lo) lo = painted;
          final double? best = iqraFaceBest[key];
          if (best == null || painted > best) {
            iqraFaceBest[key] = painted;
            iqraPageLayoutCache.clear();
            // Every improvement repaints the pages at the larger size that
            // still fits, so what is on screen only ever grows - never a page
            // that overflows, and never one that shrinks.
            widget.onFaceSettled?.call();
          }
        }
        iqraFaceLo[key] = lo;
        iqraFaceHi[key] = hi;
        // The first correction is proportional - the ratio the page missed its
        // box by - so the bracket starts near the answer instead of at the
        // extremes, and the search lands in two or three frames rather than
        // six. After that it is a bisection on the painted height.
        final bool first = !iqraFaceHi.containsKey(key);
        final double next = hi - lo <= 0.1
            ? lo
            : (first
                ? (painted * target / needed).clamp(lo + 0.2, hi - 0.2)
                : (lo + hi) / 2);
        if (hi - lo <= 0.1 && !_faceSettled) {
          _faceSettled = true;
          final double settled = iqraFaceBest[key] ?? lo;
          iqraDefaultFaceCache[key] = settled;
          iqraFaceBest[key] = settled;
          // Remembered across launches: the settle then happens once in the
          // life of the install, not on every cold start.
          Settings.instance.setMushafFace(key, settled);
          widget.onFaceSettled?.call();
        }
        if ((next - painted).abs() > 0.05 && !_faceAdjusted) {
          iqraDefaultFaceCache[key] = next;
          _faceAdjusted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _faceAdjusted = false;
            if (!mounted) return;
            setState(() {
              _cachedLayout = null;
              _cachedLayoutKey = null;
              final String? k = _lastSharedKey;
              if (k != null) iqraPageLayoutCache.remove(k);
            });
          });
        }
      }
    }
    if (iqraPrintFill && !_iqraPaintProbe) {
      _iqraPaintProbe = true;
      double? paintedFace;
      int paintedLines = 0;
      double? paintedHeight;
      int paragraphs = 0;
      RenderBox? walk = ro.firstChild;
      while (walk != null) {
        if (walk is RenderParagraph) {
          paragraphs++;
          paintedFace ??= walk.text.style?.fontSize;
          paintedHeight ??= walk.text.style?.height;
          try {
            final String plain = walk.text.toPlainText();
            final List<TextBox> boxes = walk.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: plain.length));
            final Set<double> tops = <double>{};
            // The trailing short boxes are the ayah's own number: the reader
            // needs it legible, so the wash goes under the words and the
            // number stays on the paper.
            final double widest = boxes.isEmpty
                ? 0
                : boxes.map((TextBox b) => b.right - b.left).reduce(math.max);
            final List<Rect> marks = <Rect>[
              for (final TextBox b in boxes)
                if (b.right - b.left >= widest * 0.25)
                  Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
            ];
            final List<Rect> numbers = <Rect>[
              for (final TextBox b in boxes)
                if (b.right - b.left < widest * 0.25)
                  Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
            ];
            if (mounted) {
              setState(() {
                _litRects = marks;
                _litRosettes = numbers;
                // The sections carry the painter: rebuilt, or the mark keeps
                // the boxes it was created with.
                _sectionsCache = null;
                _sectionsCacheKey = null;
              });
            }
            for (final TextBox b in boxes) {
              tops.add(b.top);
            }
            paintedLines = tops.length;
          } catch (_) {}
        }
        walk = ro.childAfter(walk);
      }
      final MushafPageLayout? l = _cachedLayout;
      // ignore: avoid_print
      print('iqra_PAINT page=${widget.page} paintedFace=$paintedFace '
          'paintedLines=$paintedLines paintedH=$paintedHeight paragraphs=$paragraphs '
          'layoutFace=${l?.style.fontSize} '
          'layoutNeeded=${l?.needed.toStringAsFixed(1)} '
          'layoutBox=${l?.box.toStringAsFixed(1)} '
          'layoutLines=${l?.lines} cap=${l?.capacity} '
          'layoutOverflow=${l?.overflow} realNeeded=${needed.toStringAsFixed(1)}');
      // ignore: avoid_print
      print('iqra_PAINT_TRACE\n${StackTrace.current.toString().split('\n').take(16).join('\n')}');
    }
    if (iqraPrintFill) {
      // ignore: avoid_print
      print('iqra_FIT page=${widget.page} probe=${widget.probe} '
          'face=${(_cachedLayout?.style.fontSize ?? 0).toStringAsFixed(2)} '
          'step=${Settings.instance.mushafStep} '
          'needed=${needed.toStringAsFixed(1)} box=${box.toStringAsFixed(1)} '
          'over=${(needed - box).toStringAsFixed(1)} scrolls=$scrolls');
    }
    report?.call(widget.page, scrolls);
  }

  /// The page's measured layout, and the key that says it is still the same
  /// page in the same box.
  ///
  /// [mushafPageLayout] lays the whole page's text out with a TextPainter to
  /// find its pitch, its gaps and whether it overflows. That work is a
  /// function of the page and the box it sits in, not of anything that changes
  /// while a reader reads - but it ran inside build, so every rebuild paid for
  /// it again: every turn of a page, every time the bars came up or went away,
  /// and every time the recitation moved the highlight to another ayah (owner,
  /// 30 December: «تقليب الصفحة بطيء»). It is measured again only when the
  /// page, the box, the size step, the text scale or the paper changes.
  MushafPageLayout? _cachedLayout;
  String? _cachedLayoutKey;

  /// This page as a picture at its own pixel size, and the key of the state it
  /// was taken from. Taken once per layout while the page stands still, and
  /// drawn while it turns, so a turn moves a layer instead of painting Uthmani
  /// text again on every frame.
  ui.Image? _raster;
  String? _rasterKey;
  int _rasterRetries = 0;
  double _rasterDpr = 1;
  final GlobalKey _boundaryKey = GlobalKey();

  /// This page's sections, kept until something they are drawn from changes.
  ///
  /// The list carries a tap recogniser per ayah, and a recogniser is compared
  /// by identity, so rebuilding the list made the page's paragraphs look new
  /// on every frame of a turn - and a paragraph that looks new is laid out
  /// again, which is the whole cost of turning a page. Held here, an unchanged
  /// page keeps the paragraphs it already laid out.
  List<MushafSection>? _sectionsCache;
  String? _sectionsCacheKey;

  /// The factor the page was shrunk by to fit the paper, 1 when it was not.
  /// Reported by the audit so the shrunk pages are counted, not guessed at.
  double _appliedScale = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Ayah> list = MushafLayout.instance.ayahsOfPage(widget.page);
      if (!mounted) return;
      setState(() {
        _ayahs = list;
        _loading = false;
      });
      // The page map is now synchronous, so telling the parent during this
      // frame's own build would be a setState inside build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onLoaded(widget.page, list);
        // The lines exist only once the runs have been laid out, so the edges
        // are read on the frame after the one that built them.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reportLineEdges();
        });
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }


  /// Every line box on this page, bottom edge, in global coordinates, top to
  /// bottom. A bar whose opaque edge lands on one of these hides whole lines
  /// and shows whole lines, with no row of glyph tops peeking out under it.
  void _reportLineEdges() {
    final void Function(int, List<double>)? report = widget.onLineEdges;
    if (report == null) return;
    final Stopwatch? edgeWatch = iqraPrintFlip ? (Stopwatch()..start()) : null;
    final RenderObject? root = context.findRenderObject();
    if (root == null) return;
    final List<double> edges = <double>[];
    void visit(RenderObject o) {
      if (o is RenderParagraph) {
        final String text = o.text.toPlainText();
        if (text.trim().isEmpty) return;
        final List<TextBox> boxes = o.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
          boxHeightStyle: BoxHeightStyle.includeLineSpacingMiddle,
        );
        for (final TextBox b in boxes) {
          edges.add(o.localToGlobal(Offset(0, b.bottom)).dy);
        }
        return;
      }
      o.visitChildren(visit);
    }
    visit(root);
    edges.sort();
    report(widget.page, edges);
    if (edgeWatch != null) {
      // ignore: avoid_print
      print('iqra_EDGES page=${widget.page} lines=${edges.length} '
          'ms=${(edgeWatch.elapsedMicroseconds / 1000).toStringAsFixed(1)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    iqraPageBuilds++;
    _reportScrollController();
    final IqraPageTone tone = context.pageTone;
    // Full bleed: the printed page is the screen. As a card with a margin, a
    // rounded corner and a rule around it, the paper stopped short of every
    // edge and the reader read as a picture of a page inside a box - which is
    // the first thing the owner saw when he put the two side by side.
    // The printed page's rule, drawn over the paper and under nothing: it is a
    // frame on the sheet, not a card around the page. It sits at the page's own
    // side margin, so the words keep the width the print gives them, and it
    // ignores pointers so the tap that opens an ayah still lands on the ayah.
    // No rule, no frame, no card: the owner's decision on 29 December is
    // «بدون حواف أو إطارات، الصفحة تملأ الشاشة» - the paper is the screen and
    // the words carry the printed page's margin. A drawn rule made the reader
    // read as a picture of a page inside a box.
    final Widget content = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? ErrorState(
                title: Tr.t('تعذّر عرض هذه الصفحة'),
                message: Tr.t('لم تُقرأ بيانات المصحف. أعد المحاولة.'),
                onRetry: _load,
              )
            : _ayahs.isEmpty
                ? EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: Tr.t('لا نص لهذه الصفحة'),
                    message: Tr.t('لم تُثبَّت بيانات المصحف على هذا الجهاز.'),
                  )
                : _body(context, tone);
    // Its own layer. A page of Uthmani text is the most expensive thing on the
    // screen to rasterise, and without a boundary the pager repainted the
    // whole strip it scrolls - both pages, every frame of the turn. With one,
    // the page that is not changing keeps the layer it already has, and the
    // turn moves layers instead of redrawing text (owner, 31 December: the lag
    // between one page and the next).
    // No picture is taken any more: the page either side is drawn live from
    // its own layout (the picture was a bitmap stretched into the page's slot,
    // and the turn ended by snapping to a correctly laid out page). Asking for
    // one left a timer running after every frame for an image nothing read.

    final bool turning = widget.isTurning?.call() ?? false;
    final bool showRaster = iqraTurnRaster && turning && _raster != null;
    if (showRaster) iqraRasterFrames++;
    if (iqraTurnRaster && !turning) {
      // After this frame has painted, so the picture is of a painted page.
      WidgetsBinding.instance.addPostFrameCallback((_) => _captureRaster());
    }
    return RepaintBoundary(
      key: _boundaryKey,
      child: Container(
        decoration: BoxDecoration(color: tone.page),
        child: showRaster
            // The page itself is kept, not rebuilt: offstage keeps its state
            // and its layout, and only skips painting it, so the turn ends on
            // the page that was already laid out instead of snapping to one
            // that has to be laid out again.
            ? Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Offstage(offstage: true, child: content),
                  RawImage(
                    image: _raster,
                    scale: _rasterDpr,
                    fit: BoxFit.none,
                    alignment: Alignment.topLeft,
                    filterQuality: FilterQuality.none,
                  ),
                ],
              )
            : content,
      ),
    );
  }

  /// The page is the unit: a mushaf page never scrolls, and one size serves the
  /// whole mushaf - the base step is measured so that every page fits at it.
  Widget _body(BuildContext context, IqraPageTone tone) {
    return Padding(
      // The paper is the screen; the words keep the printed page's margin. The
      // margin is on the text, not on a card around it - that distinction is
      // the whole difference between this and the version he rejected.
      // The print keeps a thin margin at the head and foot of the paper, not
      // the 20 dp this used to hold: with 20 top and bottom the words stopped
      // 5% above the foot of the screen where the owner's own page reaches
      // within 0.6%.
      padding: EdgeInsets.only(
        top: IqraSpace.s2,
        bottom: IqraSpace.s1,
        left: MediaQuery.sizeOf(context).width * _kPageSideMarginShare,
        right: MediaQuery.sizeOf(context).width * _kPageSideMarginShare,
      ),
      child: LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
        // The glyph size comes from the width this page actually got, measured
        // here rather than assumed from a device name.
        // The size is the printed page's, measured on the video: the body of a
        // letter is 5.74% of the screen's width, so the face is set from the
        // width rather than from a table of phone names. The owner's numbers,
        // not an impression: 31 px of 540.
        // The chosen size scales the printed face: the smallest step is the
        // printed page's own face, and the four larger ones grow it. Without
        // this the size selector moved a number and nothing on the page.
        // A page drawn from the print's own division takes its face from the
        // widest line in the book, not from a share of the screen: at 20 the
        // longest line of the 604 pages measures 576.5 px, so the size that
        // fills this column exactly is the size at which no line anywhere can
        // wrap into a sixteenth. The pitch is the print's 2.58 faces and the
        // page is fifteen of them, so the block is the same height on every
        // page and the page is centred in the frame instead of stretched to it.
        // The face is the shipped app's own: measured off its page frame, the
        // body of a letter is 4.6% of the screen's width - 18 dp on a 390 dp
        // screen - and the leading is 2.58 faces. Its page carries thirteen to
        // sixteen wrapped lines at that size, so no line count is imposed.
        // The size that is drawn is the size that was chosen. This used to be
        // a share of the screen's width (5.51% x width), which quietly replaced
        // every step's face with a bigger one: at the default it drew 21.49
        // where the fit step asks for 18.7, so pages wrapped into 17-21 lines
        // where the paper holds fifteen, and the pitch was then squeezed to
        // make them fit. The fit is what guarantees fifteen lines a page.
        final TextStyle fitStyle = IqraMushafText.fittedFor(c.maxWidth,
            step: Settings.instance.mushafStep, color: tone.ink);
        // The default face is computed from this device's own box, not a
        // constant measured on someone else's phone. 18.7 is the size at which
        // the densest page of the mushaf (552) fits a 730 dp box; the box this
        // page actually got scales it, and 10 dp of the box is held back so the
        // worst page clears it by a real margin instead of by 2 dp. Measured
        // before this: a fixed 18.7 overflowed page 552 by 2 dp at 304 wide and
        // cleared it by 2.3 dp at 356 and 390 - a rounding error, not a margin.
        // The default step's face is not computed here at all: it is searched
        // in iqraFitPage against the box below. Four formulas were wrong
        // because each predicted the height instead of asking for it.
        final double faceSize = Settings.instance.mushafStep == 0
            ? kMushafFitFace
            : (fitStyle.fontSize ?? kMushafFitFace);
        // The drawn face is the computed one: the style carries it, so nothing
        // downstream can paint a size the rule above did not choose.
        final TextStyle fitted = fitStyle.copyWith(fontSize: faceSize);
        // The line pitch is the video's, not the font's default: 11.5% of the
        // width between one line's start and the next. Derived here so every
        // screen gets the same rhythm the printed page has.
        // The leading is the shipped app's own share of the width, not a
        // multiple of the face: at its page, the gap between one line's start
        // and the next is 11.7% of the screen's width, and that is what puts
        // its page 129 - al-An'am 9 to 18, the page in the owner's own frame -
        // on fifteen lines.
        // The print's own pitch: the box over its fifteen lines, not a share
        // of the screen's width. As a share of the width (9344963) the leading
        // never moved with the chosen face, so a bigger size packed more lines
        // into the same box: measured, the type grew 49% from the first step to
        // the last while the pitch fell 31% and the leading ratio reached 0.99.
        // The width share stays as a floor so a narrow phone is never tighter
        // than the frame the owner approved.
        // One rule for the whole mushaf: the leading is the face times the
        // ratio the version he remembers as correct had (21.49 face, 45.63
        // pitch = 2.123). Type and spacing grow together at every step, so the
        // ratio is a constant and a page that does not fit gets taller instead
        // of being squeezed. At the default this reproduces that version
        // exactly: 736 needed in a 742 box.
        final double pitch = faceSize * kMushafPitchOverFace;
        // The box the page's words actually get, not the frame's own height.
        // The frame at 304 wide is 630 dp tall and the column inside it is 538,
        // because the page carries 92 dp of its own head and foot padding - so
        // a face computed from 630 set every page for a paper 92 dp taller than
        // the one it was painted on, and page 552 needed 646 dp in 538.
        // The strip at the foot is part of the frame, not of the paper: the
        // words are fitted to what is left after it, or a page that "fits" is
        // exactly one strip taller than the area the reader can see and its
        // last line is drawn under the player card.
        final double pageBox = c.maxHeight -
            widget.bottomClearance -
            (IqraSpace.s6 + widget.topClearance + IqraSpace.s6 - kPageAbsorbDp);
        // The frame's own head and foot padding sits inside it, so the outer
        // box is reported: a probe given this height sees the same inner box.
        widget.onBox?.call(
            c.maxWidth / (1 - 2 * _kPageSideMarginShare), c.maxHeight);
        _lastFitWidth = c.maxWidth;
        final TextStyle base = fitted.copyWith(
          height: (fitted.fontSize == null || fitted.fontSize == 0)
              ? fitted.height
              : pitch / fitted.fontSize!,
        );
        final Stopwatch? flipWatch = iqraPrintFlip ? (Stopwatch()..start()) : null;
        final String sectionsKey = <String>[
          '${widget.highlightSurah}:${widget.highlightAyah}',
          '${Settings.instance.mushafStep}',
          '${tone.page.toARGB32()}',
          '${Notes.instance.has}',
          '${base.fontSize}',
          '${base.color?.toARGB32()}',
        ].join('|');
        final List<MushafSection> sections;
        if (_sectionsCache != null && _sectionsCacheKey == sectionsKey) {
          sections = _sectionsCache!;
        } else {
          sections = _sections(context, tone, base);
          _sectionsCache = sections;
          _sectionsCacheKey = sectionsKey;
        }
        final int sectionsUs = flipWatch?.elapsedMicroseconds ?? 0;
        // A page whose surah ends on it can be short, and page 1 is the one
        // page the print gives its own composition to: the band sits low and
        // the block follows it, measured off the Madinah scan.
        //
        // Page 2 used to inherit that, and it was wrong. He saw it at once:
        // «الفاتحه والبقره بيبدئو من نصف الصفحه ليه؟» - page 2 put البقرة at a
        // third of the frame with paper above it. The print starts page 2 at
        // the top line like any body page, and so does this now. Every page
        // from 2 on is anchored to the top line, because a hafiz reads by
        // position and a page that starts lower is a different page.
        // Every page starts at the top line and fills the paper down to the
        // foot - page 1 included. The print centres الفاتحة in its own page and
        // this reader used to copy that, which left a dead band of paper over
        // the words; the owner's decision on 29 December is that the page fills
        // the screen («الصفحة تملأ الشاشة، النص يبدأ من أعلى هامش الصفحة»).
        // Page 1 is the print's own composed page: الفاتحة sits in the middle
        // of the paper with its head above it, not pinned to the top line
        // (owner, 29 December: «الفاتحة تبدأ من منتصف الصفحة زي المصحف»). Every
        // other page is anchored to the top line, because a hafiz reads by
        // position.
        final ShortPagePlacement place = widget.page == 1
            ? ShortPagePlacement.centreAll
            : ShortPagePlacement.top;
        final String layoutKey = <String>[
          c.maxWidth.toStringAsFixed(2),
          c.maxHeight.toStringAsFixed(2),
          '${Settings.instance.mushafStep}',
          MediaQuery.textScalerOf(context).scale(100).toStringAsFixed(2),
          tone.page.toARGB32().toString(),
          Tr.isEnglish ? 'en' : 'ar',
        ].join('|');
        // The measured face for this box changed: nothing laid out before it is
        // worth keeping, and the page must be drawn again at the new size.
        final String faceKey =
            '${c.maxWidth.toStringAsFixed(1)}x${pageBox.toStringAsFixed(1)}';
        final double? bestFace = iqraFaceBest[faceKey];
        if (_cachedBestFace != bestFace) {
          _cachedBestFace = bestFace;
          _cachedLayout = null;
          _cachedLayoutKey = null;
        }
        final String sharedKey = '${widget.page}|$layoutKey';
        _lastSharedKey = sharedKey;
        final MushafPageLayout? shared = iqraPageLayoutCache[sharedKey];
        final MushafPageLayout? cached = _cachedLayout;
        final MushafPageLayout layout;
        if (cached != null && _cachedLayoutKey == layoutKey) {
          layout = cached;
        } else if (shared != null) {
          // Measured while the page he was on stood still, so this frame only
          // draws it.
          layout = shared;
          _cachedLayout = layout;
          _cachedLayoutKey = layoutKey;
        } else {
          // Two rules the owner set on 30 December, both about fitting the
          // paper without ever changing the face:
          //
          // 1. A page that runs over its box narrows its leading, never its
          //    glyph, and never by more than 8%: the print's rhythm gives way a
          //    little before a page is allowed to scroll. Past 8% the page
          //    keeps the narrowest leading and scrolls, and the audit reports
          //    it rather than hiding it.
          // 2. A short page is centred in the paper - the spare room is split
          //    above and below - and is not enlarged to fill it. The face is
          //    one value for the whole mushaf.
          late MushafPageLayout built;
          late double scale;
          final ({MushafPageLayout layout, double scale, double face}) fit = iqraFitPage(
            sections: sections,
            sectionsAt: (TextStyle shrunk) => _sections(context, tone, shrunk),
            base: base,
            width: c.maxWidth,
            height: pageBox,
            scaler: MediaQuery.textScalerOf(context),
            place: place,
            pitch: pitch,
            faceSize: faceSize,
            probe: widget.probe,
          );
          scale = fit.scale;
          built = fit.layout;
          iqraPageLayouts++;
          _appliedScale = scale;
          layout = built;
          _cachedLayout = layout;
          _cachedLayoutKey = layoutKey;
          // The probe measures at trial sizes; only a page the reader could
          // actually be shown may leave its layout for others to draw.
          if (!widget.probe) iqraRememberPageLayout(sharedKey, layout);
          _warmNeighbours(
            page: widget.page,
            layoutKey: layoutKey,
            tone: tone,
            base: base,
            width: c.maxWidth,
            height: pageBox,
            scaler: MediaQuery.textScalerOf(context),
            place: place,
            pitch: pitch,
            faceSize: faceSize,
          );
        }
        if (iqraPrintFill) {
          // ignore: avoid_print
          print('iqra_FILL page=${widget.page} step=${Settings.instance.mushafStep} '
              'box=${c.maxHeight.toStringAsFixed(1)} '
              'needed=${layout.needed.toStringAsFixed(1)} '
              'fill=${layout.fill.toStringAsFixed(3)} '
              'over=${layout.overflow} '
              'overBy=${layout.overflowBy.toStringAsFixed(1)} '
              'lines=${layout.lines} cap=${layout.capacity} '
              'topGap=${layout.topGap.toStringAsFixed(1)} '
              'scale=${_appliedScale.toStringAsFixed(2)}');
        }
        final int layoutUs = flipWatch?.elapsedMicroseconds ?? 0;
        final List<Widget> flow = _flow(context, sections, layout.style, tone);
        if (flipWatch != null) {
          // ignore: avoid_print
          print('iqra_FLIP page=${widget.page} '
              'sections=${(sectionsUs / 1000).toStringAsFixed(1)}ms '
              'measure=${((layoutUs - sectionsUs) / 1000).toStringAsFixed(1)}ms '
              'flow=${((flipWatch.elapsedMicroseconds - layoutUs) / 1000).toStringAsFixed(1)}ms '
              'cached=${_cachedLayoutKey == layoutKey}');
        }
        if (layout.topGap > 0) {
          final Widget gap = SizedBox(height: layout.topGap);
          if (layout.gapAfterBand && flow.isNotEmpty) {
            flow.insert(1, gap);
          } else {
            flow.insert(0, gap);
          }
        }
        final EdgeInsets pagePad = EdgeInsets.only(
          top: layout.topPad + IqraSpace.s6 + widget.topClearance,
          bottom: IqraSpace.s6 - kPageAbsorbDp,
        );
        final Widget page = ClipRect(
          child: Padding(
            // A book's own margins, equal at the head and the foot, and on top
            // of them the page's own gap. The first line used to sit against
            // the bar with no paper above it (owner, 29 December: «مفيش هامش
            // علوي للصفحة ... لازم هامش علوي زي هامش الكتاب»).
            // The fit test lets a page absorb kPageAbsorbDp past the box, and
            // the Column has to be given that same slack or it reports a
            // RenderFlex overflow of exactly that amount on the densest pages
            // at the largest size (measured: 2.0 px on 24 pages, step 4).
            padding: pagePad,
            child: Column(
              key: _columnKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: flow,
            ),
          ),
        );
        // A printed page's ayahs are fixed, so a page taller than the box at
        // the reader's chosen size scrolls inside its own frame. It is never
        // re-paginated and never shrunk: shrinking it would make the size
        // control lie, because the number would go up while the text did not.
        //
        // The scroll wrapper is always there and carries no padding of its own:
        // with the page shorter than the viewport it cannot scroll and lays out
        // exactly as it did before, so every ordinary size is untouched, and a
        // page that does not fit can never be squeezed into a RenderFlex
        // overflow - which is what used to clip the last lines at 2.0 (29 px on
        // page 42, 4 px on 28 pages of the first 176).
        //
        // Whether the page really fits is measured after layout and only
        // reported: that is the number the ⇅ mark is drawn from. The TextPainter
        // prediction comes out short of it, and a page that is clipped without
        // knowing it is a page whose last line is gone and whose mark never
        // appears (page 552 at the second size step, 30 December).
        //
        // It must not be wrapped in a FittedBox: that lays its child out with
        // unbounded width, the stretch Column then hands every Text an infinite
        // width, and the subtree either throws or scales to nothing - which is
        // how a page came out blank at the first size step.
        final double columnBox = c.maxHeight - pagePad.vertical;
        final void Function(int, bool)? report = widget.onOverflow;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _measureRealFit(columnBox, report);
        });
        return Padding(
          padding: EdgeInsets.only(bottom: widget.bottomClearance),
          child: SingleChildScrollView(
            primary: false,
            controller: _scroll,
            physics: const ClampingScrollPhysics(),
            child: page,
          ),
        );
      }),
    );
  }

  List<MushafSection> _sections(BuildContext context, IqraPageTone tone,
      [TextStyle? base]) {
    final s = Settings.instance;
    return mushafSections(
      ayahs: _ayahs,
      tone: tone,
      showNumbers: true,
      numeral: s.n,
      hasNote: Notes.instance.has,
      surahName: _surahNameOf,
      onAyahTap: (Ayah a) => widget.onAyahTap(context, a),
      surahMeta: surahHeaderMeta,
      highlightSurah: widget.highlightSurah,
      highlightAyah: widget.highlightAyah,
      highlightColor: highlightWash(context, tone),
      markerSize: base == null ? null : (base.fontSize ?? 17) * 1.15,
      // The print's own lines: the page is drawn line by line instead of
      // wrapped, so every page breaks where the book breaks. This was switched
      // off on the strength of one video frame; the owner's ruling is that the
      // division is data, not a calculation - a wrap can only ever land on the
      // print's lines at one screen size, and the page is fifteen lines on
      // every phone. Wrapping stays as the fallback for a page whose division
      // is not loaded yet.
    );
  }

  /// The page as a mushaf page: ayahs run continuously across the width and
  /// wrap, with the ayah marker inline at the end of each ayah, the basmala
  /// centred on its own line, and the surah header above each run.
  List<Widget> _flow(BuildContext context, List<MushafSection> sections, TextStyle style,
      IqraPageTone tone) {
    final out = <Widget>[];
    for (final sec in sections) {
      if (sec.showBand) out.add(SurahBand(name: sec.name, meta: sec.meta));
      if (sec.bismillah != null) {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: IqraSpace.s3h, top: IqraSpace.s1),
          child: Builder(builder: (BuildContext context) {
            final TextStyle bis = style.copyWith(fontSize: (style.fontSize ?? 16) - 1);
            // A plain centred line. al-Fatiha's basmala never comes through
            // here: there it is ayah 1 and is drawn in the run, in its place.
            final Widget line = Text.rich(
              TextSpan(text: sec.bismillah!),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: bis,
              strutStyle: mushafStrut(bis),
              textHeightBehavior: const TextHeightBehavior(),
            );
            // The basmala is part of the recitation: the maps time it as ayah
            // 0, and while its audio runs this is the line that is lit. Same
            // wash as an ayah, behind the whole centred line, because the
            // basmala is a line of its own rather than a run inside one.
            final bool litB = widget.highlightAyah == 0 &&
                widget.highlightSurah == sec.surah;
            if (!litB) return line;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: highlightWash(context, tone),
                borderRadius: BorderRadius.circular(IqraRadius.rSm),
              ),
              child: line,
            );
          }),
        ));
      }
      final bool lit = sec.litStart != null;
      if (lit) {
        _litStart = sec.litStart!;
        _litEnd = sec.litEnd ?? sec.litStart!;
        if (!_litProbed && iqraPrintFill) {
          _litProbed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final RenderObject? ro = _litRunKey.currentContext?.findRenderObject();
            if (ro is! RenderParagraph) {
              // ignore: avoid_print
              print('iqra_BOXES not-a-paragraph ${ro.runtimeType}');
              return;
            }
            final List<TextBox> boxes = ro.getBoxesForSelection(
                TextSelection(baseOffset: _litStart, extentOffset: _litEnd));
            // ignore: avoid_print
            print('iqra_BOXES page=${widget.page} ayah=${sec.surah} '
                'range=$_litStart..$_litEnd count=${boxes.length} '
                'paraWidth=${ro.size.width.toStringAsFixed(1)} '
                'paraHeight=${ro.size.height.toStringAsFixed(1)}');
            for (final TextBox b in boxes) {
              // ignore: avoid_print
              print('iqra_BOX left=${b.left.toStringAsFixed(1)} '
                  'top=${b.top.toStringAsFixed(1)} '
                  'right=${b.right.toStringAsFixed(1)} '
                  'bottom=${b.bottom.toStringAsFixed(1)}');
            }
          });
        }
      }
      final Widget run = Text.rich(
        key: lit ? _litRunKey : null,
        TextSpan(children: sec.spans),
        style: style,
        strutStyle: mushafStrut(style),
        textHeightBehavior: const TextHeightBehavior(),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      );
      // The tap must resolve against THIS run's own paragraph. Handing the
      // page's context down made _paragraphIn return the first paragraph in the
      // page - the surah band - so every tap was measured against the band's
      // tiny offsets and landed on the page's first ayah.
      out.add(Builder(builder: (BuildContext runContext) => GestureDetector(
        onTapUp: (TapUpDetails details) => _onPageTap(runContext, details, sec),
        // The shipped reader opens the ayah panel on a long press, and the
        // owner read its absence as the panel not existing at all. Both
        // gestures open it now.
        onLongPressStart: (LongPressStartDetails details) =>
            _onPageLongPress(runContext, details, sec),
        child: sec.litStart == null
            ? run
            : Stack(
                children: <Widget>[
                  Positioned.fill(
                    // The mark has a layer of its own: while the recitation
                    // moves it the page's text must not be repainted with it.
                    child: RepaintBoundary(
                      child: CustomPaint(
                      painter: AyahHighlightPainter(
                        spans: sec.spans,
                        placeholders: sec.placeholders,
                        style: style,
                        start: sec.litStart!,
                        end: sec.litEnd ?? sec.litStart!,
                        wash: highlightWash(runContext, tone),
                        live: _litRects,
                        liveRosettes: _litRosettes,
                      ),
                      ),
                    ),
                  ),
                  run,
                ],
              ),
      )));
    }
    return out;
  }

  /// The tapped ayah is the one whose characters are under the finger. The
  /// text is laid out by Flutter, so its own paragraph is the authority: the
  /// tap is turned into a character offset and matched against the ranges
  /// recorded while the spans were built.
  void _onPageTap(BuildContext context, TapUpDetails details, MushafSection sec) {
    _openAyahAt(context, details.globalPosition, sec);
  }

  void _onPageLongPress(
      BuildContext context, LongPressStartDetails details, MushafSection sec) {
    _openAyahAt(context, details.globalPosition, sec);
  }

  void _openAyahAt(BuildContext context, Offset global, MushafSection sec) {
    if (_ayahs.isEmpty || sec.hits.isEmpty) return;
    final RenderParagraph? para = _paragraphIn(context);
    AyahHit? hit;
    if (para != null) {
      final TextPosition at =
          para.getPositionForOffset(para.globalToLocal(global));
      hit = ayahHitAt(sec.hits, at.offset);
    }
    // No paragraph means the tap could not be measured. Doing nothing is
    // right; opening the page's first ayah was worse than nothing.
    if (hit == null) return;
    for (final Ayah a in _ayahs) {
      if (a.surah == hit.surah && a.ayah == hit.ayah) {
        widget.onAyahTap(context, a);
        return;
      }
    }
  }

  /// The paragraph that actually drew this run, wherever it sits under the
  /// tapped box (a highlight wraps the text in a Stack, so it is not always
  /// the box's own render object).
  RenderParagraph? _paragraphIn(BuildContext context) {
    final RenderObject? root = context.findRenderObject();
    if (root == null) return null;
    RenderParagraph? found;
    void visit(RenderObject o) {
      if (found != null) return;
      if (o is RenderParagraph) {
        found = o;
        return;
      }
      o.visitChildren(visit);
    }
    visit(root);
    return found;
  }
}

String _surahNameOf(int n) => _names[n] ?? '';

/// مكية / مدنية · عدد الآيات · الجزء - every part of it read from the database:
/// surahs.revelation_type, surahs.ayah_count, and the juz of the section's own
/// first ayah. Nothing here is typed in by hand.
String surahHeaderMeta(int surah, int juz) {
  final s = Settings.instance;
  final Surah? row = _surahRows[surah];
  if (row == null) return Tr.t('الجزء {n}', <String, String>{'n': s.n(juz)});
  return '${Tr.t(row.kindAr)} · ${ayahCountPhrase(row.ayahCount, latin: s.latinDigits)} · ${Tr.t('الجزء {n}', <String, String>{'n': s.n(juz)})}';
}

/// The journey the owner described: القرآن ← القارئ ← السورة ← التلاوة.
///
/// A reciter is chosen on the reciters list, then the surah on this page, then
/// the recitation starts at ayah 1 of that surah. All 114 are listed with the
/// name the mushaf prints (surahs.name_ar_tashkeel). Timings are fetched per
/// surah, so the badge marks the surahs already on this device; the header says
/// what the recitation offers for the rest, rather than promising a highlight
/// it cannot know about yet.
class SurahPickerPage extends StatefulWidget {
  const SurahPickerPage({super.key, required this.recitation});
  final Recitation recitation;

  @override
  State<SurahPickerPage> createState() => _SurahPickerPageState();
}

class _SurahPickerPageState extends State<SurahPickerPage> {
  List<Surah> _surahs = const [];
  Set<int> _cached = <int>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Surah> list = await Content.instance.surahs();
    final Set<int> cached =
        await TimingRepository.instance.cachedSurahs(widget.recitation.code);
    // Warm the surah he is most likely to start, while he is still reading the
    // list: the first resolve in a process is the only cost this page can move
    // off the play tap (48 ms cold against 70 us warm, measured).
    final int likely = Settings.instance.lastSurah ?? 1;
    unawaited(AudioService.instance.warm(widget.recitation, likely));
    if (!mounted) return;
    setState(() {
      _surahs = list;
      _cached = cached;
      _loading = false;
    });
  }

  Future<void> _play(Surah s) async {
    final List<Ayah> ayahs = await Content.instance.ayahsOfSurah(s.number);
    if (ayahs.isEmpty || !mounted) return;
    Settings.instance.reciterCode = widget.recitation.code;
    // Choosing a surah used to open the full player on top of the reader, and
    // closing it put him back on the page he had been reading - so he had to
    // find the surah himself while the recitation ran three or four ayahs
    // ahead. The flow ends on the page instead: the reader is told which surah
    // to open, the stack above it comes off, and the compact player is what
    // plays while he reads.
    // The stack first: the picker and the reciters list come off, and the
    // reader stays if it is already open. Popping to the root took an open
    // reader with it, so the request that moves the page had nothing left to
    // move and he was left on the index hunting for the surah while the voice
    // ran on - which is exactly what he reported.
    final NavigatorState nav = Navigator.of(context, rootNavigator: true);
    nav.popUntil((Route<dynamic> r) =>
        r.isFirst || r.settings.name == ReaderPage.routeName);
    // Then the landing: an open reader follows the request, and with none open
    // the request is set before the reader is pushed, so it opens following.
    AudioService.instance.followRequest.value = s.number;
    if (!ReaderPage.isOpen) {
      nav.push(MaterialPageRoute<void>(
        settings: const RouteSettings(name: ReaderPage.routeName),
        builder: (_) => ReaderPage(surah: s.number, ayah: 1),
      ));
    }
    // The voice starts after the page is his. Waiting for the decoder first
    // meant a slow or failed start left him nowhere, and the landing is the
    // thing he asked for.
    await AudioService.instance.play(
      rec: widget.recitation,
      surahNo: s.number,
      name: s.displayName,
      ayahCount: ayahs.length,
      startAyah: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(widget.recitation.name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(IqraSpace.s5, IqraSpace.s4, IqraSpace.s5, IqraSpace.s3),
                  child: Text(
                    widget.recitation.highlightAvailable
                        ? Tr.t('تلاوة مع توقيت الآيات. يُجلب توقيت كل سورة عند تشغيلها')
                        : Tr.t('تلاوة عامة. لا تظليل آية بآية لهذا القارئ'),
                    style: t.bodySmall,
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: _surahs.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: p.hairline),
                    itemBuilder: (BuildContext context, int i) {
                      final Surah s = _surahs[i];
                      final bool cached = _cached.contains(s.number);
                      // 72 dp a row: the name at 18, the metadata at 12, and
                      // the space taken out of the padding rather than out of
                      // the metadata line. The tap target stays 48 dp.
                      return InkWell(
                        onTap: () => _play(s),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 72),
                          padding: const EdgeInsets.symmetric(
                              horizontal: IqraSpace.s5, vertical: IqraSpace.s3),
                          child: Row(
                            children: <Widget>[
                              // Scripture numerals beside a scripture name.
                              SizedBox(
                                width: 34,
                                child: Text(
                                  Settings.instance.n(s.number),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: IqraFonts.mushaf,
                                    fontSize: 14,
                                    height: 1.2,
                                    color: p.inkTertiary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      s.displayName,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: IqraFonts.mushaf,
                                        fontSize: IqraType.subtitle.size,
                                        height: 1.3,
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '${s.kindAr} · '
                                      '${ayahCountPhrase(s.ayahCount, latin: Settings.instance.latinDigits)}',
                                      style: TextStyle(
                                        fontSize: IqraType.caption.size,
                                        height: 1.35,
                                        color: p.inkTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (cached)
                                Icon(Icons.graphic_eq, size: 18, color: p.prayerNext),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class SurahBand extends StatelessWidget {
  const SurahBand({super.key, required this.name, this.meta});
  final String name;

  /// The metadata line under the name, already formatted from the database.
  final String? meta;

  /// Vertical margin above and below the header.
  static const double margin = 5;

  /// The name's line box at 22 / 1.3.
  static const double nameLine = 22 * 1.3;

  /// The metadata line's box at 11 / 1.35.
  static const double metaLine = 11 * 1.35;

  /// The band's total height, so a page can be measured before it is laid out.
  /// margin + rule row + gap + name + gap + meta + margin.
  /// test/page_fit_test.dart asserts the drawn band really is this tall.
  static const double extent =
      margin + 4 + 3 + nameLine + 2 + metaLine + margin;

  @override
  Widget build(BuildContext context) {
    final tone = context.pageTone;
    // The surah header's rule stays the page tone's own mark colour. Gold was
    // tried here and withdrawn: at real size it either went olive against the
    // glyphs or washed out on the cream, and the medallions' terracotta is the
    // only one of the three that separates the mark from the words.
    final Color rubric = tone.marker;
    final Color ink = tone.ink.withOpacity(0.92);
    final Color secondary = tone.ink.withOpacity(0.55);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: margin),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Container(height: 1, color: rubric.withOpacity(0.45))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s3),
                child: Transform.rotate(
                  angle: 0.785398,
                  child: Container(width: 4, height: 4, color: rubric.withOpacity(0.7)),
                ),
              ),
              Expanded(child: Container(height: 1, color: rubric.withOpacity(0.45))),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: TextStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: IqraType.h1.size,
              height: 1.3,
              color: ink,
            ),
          ),
          if (meta != null) ...<Widget>[
            const SizedBox(height: 2),
            // Every number on the page is one family: the words stay in the
            // interface face, the numerals are set in the scripture face.
            // The metadata is interface text, so it is set in the interface
            // face - including its numerals. Setting the digits in the mushaf
            // face drew them as the print's ringed ornamental numerals, which
            // read as empty boxes at this size.
            Text(
              meta!,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                fontSize: IqraType.micro.size,
                height: 1.35,
                color: secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The page the card opens, set as the printed page is set.
///
/// It is the card's whole point: a page number is a fact, two lines of the page
/// are the thing he was reading.
class _PageSlice extends StatelessWidget {
  const _PageSlice({
    required this.page,
    required this.surah,
    required this.ayah,
    required this.empty,
  });
  final int page;

  /// The verse he stopped at. The slice begins there, not at the top of the
  /// page: a card that previews the page from its first line shows him a verse
  /// he has already read, and the one he is coming back to is somewhere below,
  /// out of the two lines the card has (owner, 31 December).
  final int? surah;
  final int? ayah;
  final bool empty;

  /// About 5% of the card's own width, measured off the shipped card's frame on
  /// 29 December: that card is 392 dp wide and sets its slice at 19 dp. A fixed
  /// number ran off the edge on a narrow phone and grew past the card when the
  /// system text size went up.
  static const double _sizeRatio = 0.0497;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPageTone tone = context.pageTone;
    if (empty) {
      return Text(Tr.t('لم تُسجّل موضعًا بعد'),
          style: t.bodySmall?.copyWith(color: tone.ink));
    }
    return FutureBuilder<List<Ayah>>(
      future: Content.instance.ayahsOfPrintedPage(page),
      builder: (BuildContext c, AsyncSnapshot<List<Ayah>> snap) {
        final List<Ayah> rows = snap.data ?? const <Ayah>[];
        if (rows.isEmpty) {
          return Text(Tr.t('صفحة {n}', <String, String>{'n': Settings.instance.n(page)}),
              style: t.bodySmall?.copyWith(color: tone.ink));
        }
        return LayoutBuilder(
          builder: (BuildContext c, BoxConstraints box) {
            final double w = box.maxWidth;
            final double size = (w * _sizeRatio).clamp(14.0, 20.0);
            // The slice is a picture of the page, so it takes only a little of
            // the system's text scale. At 1.3 it grew past the card and cut a
            // word in half, which the owner saw on 29 December.
            final double scale =
                MediaQuery.textScalerOf(c).scale(1).clamp(1.0, 1.1);
            final TextScaler ts = TextScaler.linear(scale);
            TextStyle style(double s) => TextStyle(
                  fontFamily: IqraFonts.mushaf,
                  fontSize: s,
                  height: 1.9,
                  color: tone.ink.withAlpha(235),
                );

            bool fits(String text, double s) {
              final TextPainter tp = TextPainter(
                text: TextSpan(text: text, style: style(s)),
                textDirection: TextDirection.rtl,
                maxLines: 2,
                textScaler: ts,
              )..layout(maxWidth: w);
              final bool ok = !tp.didExceedMaxLines;
              tp.dispose();
              return ok;
            }

            int longestRun(List<String> words, double s) {
              int lo = 0;
              int hi = words.length;
              while (lo < hi) {
                final int mid = (lo + hi + 1) ~/ 2;
                if (fits(words.take(mid).join(' '), s)) {
                  lo = mid;
                } else {
                  hi = mid - 1;
                }
              }
              return lo;
            }

            // Whole words only: the longest run of complete words that fits in
            // two lines, found by halving. A word cut in half in scripture
            // reads as a mistake, so the slice ends where a word ends even if
            // that leaves room on the line.
            // Where he stopped inside the page. A page that does not hold the
            // stored verse - a stale position, or a page read from the print's
            // own division - falls back to the top of the page rather than
            // showing nothing.
            int start = 0;
            if (surah != null && ayah != null) {
              final int at = rows.indexWhere(
                  (Ayah a) => a.surah == surah && a.ayah == ayah);
              if (at > 0) start = at;
            }
            final List<String> words = rows
                .skip(start)
                .take(4)
                .map((Ayah a) => a.text)
                .join(' ')
                .split(' ')
                .where((String x) => x.isNotEmpty)
                .toList();
            double use = size;
            int run = longestRun(words, use);
            // Nothing worth reading fits at this size - a very narrow card or a
            // very long first ayah: step the size down until it does.
            while (run < 6 && use > 11) {
              use -= 0.5;
              run = longestRun(words, use);
            }
            return Text(
              words.take(run).join(' '),
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.clip,
              textDirection: TextDirection.rtl,
              textScaler: ts,
              style: style(use),
            );
          },
        );
      },
    );
  }
}
