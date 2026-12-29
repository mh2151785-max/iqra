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
import '../core/strings.dart';

/// The one grid the launch screen and the four walkthrough pages share, so the
/// six of them read as one family: one margin, one ornament width, one button
/// height, one mark size.
class WelcomeMetrics {
  /// The diameter of one page dot.
  static const double dot = 8;

  /// The width of the dot for the page you are on: a pill, not a dot, so the
  /// current page reads at a glance and the others stay quiet.
  static const double dotActive = 18;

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

/// One page of the walkthrough: a headline and the line under it.
class WelcomeSlide {
  const WelcomeSlide(
      this.icon, this.headline, this.subline, this.explanation);

  /// Drawn inside the medallion, from the app's own icon set: the Quran tab's
  /// book, a calendar for the plan, the Prayer tab's mosque, the Adhkar tab's
  /// quotation mark. There is no beads glyph in the set and the misbaha itself
  /// is drawn, not an icon, so the adhkar page wears the adhkar tab's mark.
  final IconData icon;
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
  static const String headline = 'اقرأ. القرآن كامل على هاتفك.';
  static const String subline = 'مجانًا، وبدون إنترنت.';

  static const String next = 'التالي';
  static const String start = 'ابدأ';
  static const String skip = 'تخطي';

  static const List<WelcomeSlide> slides = <WelcomeSlide>[
    WelcomeSlide(Icons.menu_book_outlined, headline, subline,
        'اقرأ بالوضع الذي يريحك، وأكمل من حيث توقفت.'),
    WelcomeSlide(
      Icons.calendar_month_outlined,
      'ختمة القرآن في مدة تحددها.',
      'ويحسب لك ما تقرأه كل يوم.',
      'اختر المدة، ويقسم التطبيق الصفحات عليك، ويخبرك إن كنت متقدمًا أو متأخرًا.',
    ),
    WelcomeSlide(
      Icons.mosque_outlined,
      'مواقيت الصلاة محسوبة لموقعك.',
      'مع تنبيه قبل الأذان.',
      'تتحدث المواقيت تلقائيًا مع موقعك، وتختار صوت الأذان.',
    ),
    WelcomeSlide(
      Icons.format_quote_outlined,
      'الأذكار بعدّاد يتذكر موضعك.',
      'صباحًا ومساءً، وبعد كل صلاة.',
      'عدّاد يحفظ ما وصلت إليه حتى لو أغلقت التطبيق.',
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
  late final Animation<double> _headScale = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.32, curve: Curves.easeOutBack),
  );
  late final Animation<double> _headFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
  );
  late final Animation<double> _rule = CurvedAnimation(
    parent: _c,
    // Ease-in-out, not ease-out: the draw is 372 ms long, and an ease-out
    // curve finished 58% of it in the first quarter, so the line read as
    // already there. This one spends its time where the eye can see it.
    curve: const Interval(0.27, 0.58, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _sub = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.52, 0.79, curve: Curves.easeOutCubic),
  );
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
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      // The app canvas, not the card white: it is the same ground the paper
      // launch screen draws, so the launch screen and the pages are one
      // picture rather than two shades of near-white.
      backgroundColor: dark ? IqraDarkColors.bg : IqraLightColors.bg,
      body: SafeArea(
        child: Column(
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
                            foregroundColor: p.inkSecondary,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: IqraSpace.s3,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(Tr.t(WelcomeCopy.skip),
                              style: t.labelLarge
                                  ?.copyWith(color: p.inkSecondary)),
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
                      opacity: _index == 0 ? _button.value : 1.0,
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
      ),
    );
  }

  Widget _slide(BuildContext context, int i) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color gold = IqraPageColors.gold(dark);
    final WelcomeSlide s = WelcomeCopy.slides[i];
    // The whole block - medallion, headline, rule, subline - is centred in the
    // space between the skip row and the button, so the air above and below it
    // is shared instead of all of it pooling under the text.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WelcomeMetrics.gutter),
      child: Center(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FadeTransition(
            opacity: _headFade,
            child: Center(
              child: Container(
                width: WelcomeMetrics.medallion,
                height: WelcomeMetrics.medallion,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: gold,
                    width: WelcomeMetrics.medallionRing,
                  ),
                ),
                child: Icon(
                  s.icon,
                  size: WelcomeMetrics.medallionIcon,
                  color: dark ? IqraDarkColors.ink : IqraLightColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: IqraSpace.s7),
          FadeTransition(
            opacity: _headFade,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(_headScale),
              child: Text(
                Tr.t(s.headline),
                textAlign: TextAlign.center,
                style: t.headlineMedium?.copyWith(height: 1.45, color: p.ink),
              ),
            ),
          ),
          const SizedBox(height: IqraSpace.s5),
          // The gold hairline, drawn from the right leftwards, with the app's
          // own diamond at its head. Its width is the ornament's, not the
          // screen's: a rule that ran the full width under a narrower headline
          // read as a divider between two things rather than as the mark under
          // one.
          Center(
            child: SizedBox(
              width: WelcomeMetrics.rule,
              height: 12,
              child: AnimatedBuilder(
                animation: _rule,
                builder: (BuildContext context, _) => CustomPaint(
                  painter: _HairlinePainter(progress: _rule.value, color: gold),
                ),
              ),
            ),
          ),
          const SizedBox(height: IqraSpace.s5),
          AnimatedBuilder(
            animation: _sub,
            builder: (BuildContext context, Widget? child) => Opacity(
              opacity: _sub.value,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - _sub.value)),
                child: child,
              ),
            ),
            child: Text(
              Tr.t(s.subline),
              textAlign: TextAlign.center,
              style: t.titleMedium?.copyWith(color: p.inkSecondary),
            ),
          ),
        ],
        ),
      ),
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(count, (int i) {
        final bool here = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: here ? WelcomeMetrics.dotActive : 6,
          height: 6,
          decoration: BoxDecoration(
            color: here ? on : off,
            borderRadius: BorderRadius.circular(WelcomeMetrics.dot / 2),
          ),
        );
      }),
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
