// The first launch's walkthrough: four pages, each one headline, one line
// under it, one button.
//
// The words are not chosen yet, so every string lives in [WelcomeCopy] and
// nowhere else: swapping one is a one-line change and no layout work. They are
// drawn through Tr like every other string, so the day they are translated they
// behave like the rest of the app.
//
// The animation is the screen's only decoration. It plays as each page arrives
// and then stops where the page rests; the walkthrough as a whole plays once,
// on the first launch, and never again: the flag is written before the first
// frame is drawn, the way the daily question records itself, so a crash during
// the animation cannot make it play twice. Nothing is blocked on it either -
// Next, Skip and the dots all answer from the first frame.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import 'widgets.dart';
import '../core/strings.dart';

/// The one grid the launch screen and the four walkthrough pages share, so the
/// six of them read as one family: one margin, one ornament width, one button
/// height, one mark size.
class WelcomeMetrics {
  /// The diameter of one page dot.
  static const double dot = 4;

  /// The width of the dot for the page you are on: a pill, not a dot, so the
  /// current page reads at a glance and the others stay quiet.
  static const double dotActive = 24;

  const WelcomeMetrics._();

  static const double gutter = IqraSpace.s7;
  static const double rule = 148;
  static const double button = 52;
  static const double mark = 112;

  /// The medallion above each page's headline: a hairline ring on the page
  /// ground with the page's own icon inside it. Quiet by design - no fill, no
  /// shadow, no gradient - so it reads as a mark and not as a sticker.
  /// The launch screen's divider: narrower than the walkthrough's ornament
  /// because it separates two centred lines and has to read as a divider
  /// rather than as a bar under a headline.
  static const double divider = 96;

  static const double medallion = 120;
  static const double medallionIcon = 44;
  static const double medallionRing = 1;
}

/// A line that comes up from below as its page arrives.
///
/// The old walkthrough faded its lines in where they already stood, so the page
/// read as a still picture that appeared at once. The shipped screen he
/// compared it against moves each line up into place as it appears - his words
/// in the list: «الشرح بييجي بأنيميشن في الكتابة من تحت». Each line gets its own
/// slice of the page's 1.2 s, so they arrive in reading order.
class _Rise extends StatelessWidget {
  const _Rise({
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final CurvedAnimation slice = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    // A mask that opens from the right, not a character-by-character fade:
    // Arabic letters join, and splitting them to fade each one breaks the
    // joins. The line is laid out once, shaped and joined, and only the window
    // over it widens - right to left, because that is the direction it is read.
    // The clipper is rebuilt on every tick: a ClipRect whose clip was read
    // once at build time would hold its first value and clip the line away
    // for good.
    return AnimatedBuilder(
      animation: slice,
      builder: (BuildContext c, Widget? child) =>
          ClipRect(clipper: _RevealClipper(slice.value), child: child),
      child: FadeTransition(
      opacity: slice,
      child: SlideTransition(
        // Measured off the owner's own recording of the shipped walkthrough:
        // the subline's top travels 12 px at 588 px wide - eight dp - over
        // about 0.4 s, fast at first and slow at the end. The distance is
        // small on purpose; what makes it read as writing is the line being
        // revealed, not the distance it moves.
        position: Tween<Offset>(
          begin: const Offset(0, 0.20),
          end: Offset.zero,
        ).animate(slice),
        child: child,
      ),
      ),
    );
  }
}

/// Widens a window over a laid-out line from its right edge leftwards.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.revealed);

  /// 0 = nothing shown, 1 = the whole line.
  final double revealed;

  @override
  Rect getClip(Size size) {
    final double t = revealed.clamp(0.0, 1.0);
    return Rect.fromLTWH(size.width * (1 - t), 0, size.width * t, size.height);
  }

  @override
  bool shouldReclip(_RevealClipper old) => old.revealed != revealed;
}

/// One page of the walkthrough: a headline and the line under it.
class WelcomeSlide {
  const WelcomeSlide(
      this.icon, this.headline, this.subline, this.explanation,
      {this.beads = false, this.mihrab = false});

  /// Drawn inside the medallion, from the app's own icon set: the Quran tab's
  /// book, a calendar for the plan, the Prayer tab's mosque, the Adhkar tab's
  /// quotation mark. There is no beads glyph in the set and the misbaha itself
  /// is drawn, not an icon, so the adhkar page wears the adhkar tab's mark.
  final IconData icon;

  /// Draw the misbaha instead of [icon]: the app's own bead loop, the same one
  /// the adhkar tab wears (owner's pick, 30 December).
  final bool beads;

  /// Draw the mihrab instead of [icon]: the app's own prayer mark (owner's
  /// pick, 30 December), the same one the prayer tab wears.
  final bool mihrab;
  final String headline;
  final String subline;

  /// The line under the subline, in the light half: what the feature actually
  /// does, for the pages whose point does not land from the headline alone.
  final String explanation;
}

/// Every string the walkthrough shows, in one place.
///
/// Placeholders, and they are meant to be replaced: nothing else in the app
/// reads them, so changing them changes nothing else.
class WelcomeCopy {
  const WelcomeCopy._();

  /// Page one's two strings, named so the common case reads plainly.
  static const String headline = 'iqra. القرآن كامل على هاتفك.';
  static const String subline = 'مجانًا، وبدون إنترنت.';

  static const String next = 'التالي';
  static const String start = 'ابدأ';
  static const String skip = 'تخطي';

  static const List<WelcomeSlide> slides = <WelcomeSlide>[
    // Page one is the welcome; the recording opens on page two, so the dots
    // there are one past the first. The order after it is the frame's: the
    // prayer times, then the khatma, then the adhkar.
    WelcomeSlide(Icons.menu_book_outlined, headline, subline,
        'اقرأ بالوضع الذي يريحك، وأكمل من حيث توقفت.'),
    WelcomeSlide(
      Icons.mosque_outlined,
      'مواقيت الصلاة محسوبة لموقعك.',
      'مع تنبيه قبل الأذان.',
      'تتحدث المواقيت تلقائيًا مع موقعك، وتختار صوت الأذان.',
      mihrab: true,
    ),
    WelcomeSlide(
      Icons.calendar_month_outlined,
      'ختمة القرآن في مدة تحددها.',
      'ويحسب لك ما تقرأه كل يوم.',
      'اختر المدة، ويقسم التطبيق الصفحات عليك، ويخبرك إن كنت متقدمًا أو متأخرًا.',
    ),
    WelcomeSlide(
      Icons.blur_on_outlined,
      'الأذكار بعدّاد يتذكر موضعك.',
      'صباحًا ومساءً، وبعد كل صلاة.',
      'عدّاد يحفظ ما وصلت إليه حتى لو أغلقت التطبيق.',
      beads: true,
    ),
  ];

  /// The button reads «التالي» on every page but the last, where it is the way
  /// into the app.
  static String buttonFor(int index) =>
      index >= slides.length - 1 ? start : next;
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onStart});

  /// Called when the last page's button or Skip is tapped.
  final VoidCallback onStart;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  final PageController _pages = PageController();
  int _index = 0;

  // The four beats, each in its own slice of the 1.2 s, and the last one ends
  // exactly on the end: nothing is still moving when the page is at rest.
  late final Animation<double> _button = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    // Written before the first frame: once means once, even if the phone dies
    // in the middle of the animation.
    unawaited(Settings.instance.markWelcomeSeen());
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    _pages.dispose();
    super.dispose();
  }

  bool get _last => _index >= WelcomeCopy.slides.length - 1;

  void _advance() {
    if (_last) {
      widget.onStart();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      // The app canvas, not the card white: it is the same ground the paper
      // launch screen draws, so the launch screen and the pages are one
      // picture rather than two shades of near-white.
      backgroundColor: dark ? IqraDarkColors.bg : IqraLightColors.bg,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // The frame's top half is one dark navy field under the whole
            // deck, with the skip line inside it: the pages are marks on that
            // field, not cards sitting on the page ground.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.sizeOf(context).height * 0.5,
              child: const ColoredBox(color: Color(0xFF131629)),
            ),
            Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Skip sits on the same line on every page and the line keeps its
            // height on the last one, so nothing below it moves when it goes.
            SizedBox(
              height: 44,
              child: _last
                  ? null
                  : Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: IqraSpace.s5,
                        ),
                        child: TextButton(
                          onPressed: widget.onStart,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: IqraSpace.s3,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(Tr.t(WelcomeCopy.skip),
                              style: t.labelLarge
                                  ?.copyWith(color: Colors.white70)),
                        ),
                      ),
                    ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: WelcomeCopy.slides.length,
                onPageChanged: (int i) {
                  setState(() => _index = i);
                  _c.forward(from: 0);
                },
                itemBuilder: _slide,
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: WelcomeMetrics.gutter),
              child: Column(
                children: <Widget>[
                  // The button fades in with page one, the way the welcome
                  // screen did. On later pages it is already there: fading it
                  // out and back in under the finger that just tapped it reads
                  // as a flicker, not as the same language.
                  AnimatedBuilder(
                    animation: _button,
                    builder: (BuildContext context, Widget? child) => Opacity(
                      opacity: 1.0,
                      child: child,
                    ),
                    child: SizedBox(
                      height: WelcomeMetrics.button,
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _advance,
                        child: Text(
                          Tr.t(WelcomeCopy.buttonFor(_index)),
                          style: t.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Dots(
                    count: WelcomeCopy.slides.length,
                    index: _index,
                  ),
                  const SizedBox(height: IqraSpace.s4),
                ],
              ),
            ),
            ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _slide(BuildContext context, int i) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    // The mark sits on the deck's dark field in every theme, so it takes the
    // night gold: the light one is a print gold and goes dull on navy.
    final Color gold = IqraPageColors.goldNight;
    final WelcomeSlide s = WelcomeCopy.slides[i];
    // The frame's page is one navy panel holding a gold mark and the headline,
    // with the line under it on the page ground beneath: a card and its
    // caption, not four centred items stacked in the middle of the screen.
    return Column(
      children: <Widget>[
        Expanded(
          flex: 50,
          child: Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: WelcomeMetrics.gutter),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _Rise(
                  animation: _c,
                  begin: 0.0,
                  end: 0.333,
                  child: s.beads
                      ? MisbahaIcon(size: 60, color: gold, medallion: true)
                      : s.mihrab
                          ? MihrabIcon(size: 60, color: gold)
                          : Icon(s.icon, size: 60, color: gold),
                ),
                const SizedBox(height: 36),
                _Rise(
                  animation: _c,
                  begin: 0.117,
                  end: 0.450,
                  child: Text(
                    Tr.t(s.headline),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: t.headlineMedium?.copyWith(
                      fontSize: 24,
                      height: 1.35,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 50,
          child: Padding(
            padding: const EdgeInsets.only(
              bottom: 20,
              left: WelcomeMetrics.gutter,
              right: WelcomeMetrics.gutter,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Two lines under the headline, as the shipped screen has
                  // them: the promise in the reader's own ink, then what the
                  // feature does, quieter. The explanation was in the data and
                  // never drawn - the page showed one line where the frame
                  // shows two.
                  _Rise(
                    animation: _c,
                    begin: 0.233,
                    end: 0.566,
                    child: Text(
                      Tr.t(s.subline),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: t.bodyLarge?.copyWith(
                        color: p.ink,
                        height: 1.7,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Rise(
                    animation: _c,
                    begin: 0.350,
                    end: 0.683,
                    child: Text(
                      Tr.t(s.explanation),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: t.bodyMedium
                          ?.copyWith(color: p.inkSecondary, height: 1.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The page dots: a pill for the page you are on, a dot for the others.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final Color on = Theme.of(context).colorScheme.primary;
    final Color off = p.borderControl.withAlpha(70);
    // The frame's dots are 4dp with 16dp between centres and a 24dp capsule
    // for the page you are on. The row follows the app's direction, so the
    // first page's capsule is the rightmost one and the row travels leftwards
    // as you go on - the owner's rule on 29 December: «النقط تمشي من اليمين
    // للشمال، والنقطة النشطة في الآخر». The row used to be forced LTR, which
    // put the capsule at the left end while the pages themselves began on the
    // right, so the first screen showed its mark at the wrong end.
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < count; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: i == index ? WelcomeMetrics.dotActive : WelcomeMetrics.dot,
            height: WelcomeMetrics.dot,
            decoration: BoxDecoration(
              color: i == index ? on : off,
              borderRadius: BorderRadius.circular(WelcomeMetrics.dot / 2),
            ),
          ),
        ],
      ],
    );
  }
}

/// A hairline that grows from the right edge to the left, with a small diamond
/// at the head - the same rule and diamond the mushaf's headings carry, so the
/// first screen belongs to the same app as the last one.
class _HairlinePainter extends CustomPainter {
  const _HairlinePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final double w = size.width * progress.clamp(0.0, 1.0);
    final double y = size.height / 2;
    final double right = size.width;
    final Paint line = Paint()
      ..color = color.withAlpha(150)
      ..strokeWidth = 1;
    // Right to left: the line starts at the right edge and its length is the
    // animation's progress.
    canvas.drawLine(Offset(right - w, y), Offset(right, y), line);
    // The diamond rides the growing head.
    final double d = 4;
    final Path diamond = Path()
      ..moveTo(right - w, y - d)
      ..lineTo(right - w + d, y)
      ..lineTo(right - w, y + d)
      ..lineTo(right - w - d, y)
      ..close();
    canvas.drawPath(diamond, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _HairlinePainter old) =>
      old.progress != progress || old.color != color;
}
