// What the app shows while it opens: the mark, the name, and the verse the app
// is named after.
//
// The owner's decision, 30 December: the opening verse of al-Alaq, because the
// app is named after it and it is the first revelation. He picked the sequence
// from a rendered video and approved it frame for frame, so the timings below
// are the ones in that video and not a fresh reading:
//
//   0 ->  300   the navy is there and the radial light comes up from nothing
// 250 ->  700   the mark settles onto the ground: 0.92 -> 1, rising, easeOutCubic,
//               at most 2% past its size and then flat
// 700 ->  800   the dot inside the arch is set down on its own: 0.6 -> 1, a
//               light bounce
// 700 ->  950   the word: one letter every 30 ms, each rising a little as it
//               fades in, easeOut
// 900 -> 1150   the gold rule opens from the middle of the word outward and the
//               diamond arrives in it
//1150 -> 1500   the verse rises into place
//1500 -> 4000   the finished screen: the verse is readable and still, and only
//               the field of dots keeps breathing, until it too stops at 3700
//               so the last frame is a held still and nothing is cut mid-motion
//
// Behind it all: 130 soft white points that twinkle (opacity only, no drift),
// and a veil over the top and bottom 30% at 58% so the edges fall into the dark
// and the content floats in the middle. Both are the owner's, from the same
// frame he approved.
//
// One controller and one builder drive all of it, so a slow phone has one
// animation to keep up with rather than a ticker per element, and nothing here
// animates a blur, a shader or a font.
//
// If the system asks for reduced motion the whole screen is laid out finished on
// its first frame and the controller never runs. That is the same picture the
// animation ends on, so nothing is lost by skipping it.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/launch_state.dart';
import '../core/settings.dart';
import '../data/content.dart';
import 'shell.dart';
import 'language_page.dart';
import 'welcome_page.dart';

/// The launch screen's two grounds: the navy the owner picked, and the app's
/// own canvas, kept so the same layout can be looked at on paper without a
/// second copy of the sequence.
enum SplashVariant { navy, paper }

class SplashStyle {
  const SplashStyle._();

  /// The ground the app ships with. A variant is chosen here, not per call, so
  /// the launch window in colors.xml and the first frame keep agreeing.
  static const SplashVariant variant = SplashVariant.navy;

  /// The launch screen's words, in one place for the same reason the
  /// walkthrough's copy is: swapping them is a one-line change.
  /// Lowercase, because that is the shape people know the app by: he wrote it
  /// «iqra» and asked for it that way, and the capital I he had been shown -
  /// first drawn, then set in the face - was wrong either way.
  static const String name = 'iqra';

  /// The verse the launch screen shows: the opening of al-Alaq, the first
  /// revelation and the verse the app is named after (owner, 30 December).
  ///
  /// It is not typed here. [loadVerse] reads it from the app's own mushaf
  /// database, the same rows the reader draws, so the launch screen cannot drift
  /// away from the scripture it quotes.
  static const int verseSurah = 96, verseAyah = 1;

  /// The verse's text, once [loadVerse] has read it. Null until then, and the
  /// screen simply shows the marks without it rather than inventing a string.
  static String? verse;

  /// Reads the verse out of the mushaf database. Awaited before the first frame
  /// so the launch screen has its text when it starts; a failure leaves [verse]
  /// null and costs the launch screen only that line.
  static Future<void> loadVerse() async {
    try {
      final Ayah? a = await Content.instance.ayahAt(verseSurah, verseAyah);
      verse = a?.text;
    } catch (_) {
      verse = null;
    }
  }

  /// The sequence as it was specified, and the length it runs at.
  ///
  /// The six stages below are written in the milliseconds the owner gave them
  /// in. He then asked for the whole thing to run in 1.4 seconds instead of 2.1,
  /// with the same stages in the same order and none of them cut short, so every
  /// boundary is scaled by [total] / [spec] in [_stage] rather than retyped: the
  /// numbers stay the ones he specified, and the letter step lands on exactly
  /// 30 ms, which is the shortest he allowed.
  static const Duration spec = Duration(milliseconds: 4000);
  /// 1.8 s, raised from 1.4 on 28 December: he saw the installed build and the
  /// mark was gone before it had landed - the launch screen read as a flash
  /// rather than a title. 1.8 is long enough for the six stages to be seen as
  /// stages and short enough that nobody waits for it; the stages keep their
  /// own proportions because every boundary is scaled by total / spec.
  static const Duration total = Duration(milliseconds: 3000);

  /// How long the screen stays before the app takes over: the sequence ends on
  /// [total] and the hand-over is the next frame, so one constant is both. It
  /// exists to cover the change from the OS's launch window to the first frame;
  /// it is not a wait for anything.
  static const int glowFrom = 0, glowTo = 300;
  static const int markFrom = 250, markTo = 700;
  static const int dotFrom = 700, dotTo = 800;
  static const int wordFrom = 700, wordTo = 950;
  static const int letterStep = 30;
  static const int ruleFrom = 900, ruleTo = 1150;
  static const int diamondFrom = 1000, diamondTo = 1180;
  static const int verseFrom = 1150, verseTo = 1500;

  /// Where the field of dots stops moving: the last third of a second is a held
  /// still, so the frame the launch screen hands over on is not a half-finished
  /// breath.
  static const int twinkleTo = 3700;

  /// The dots and the veil, from the frame the owner approved: 130 points, and
  /// a 58% darkening over the top and bottom 30% of the screen.
  static const int dotCount = 130;
  static const double veilStrength = 0.58;
  static const double veilShare = 0.30;

  /// The wordmark, in the face the owner chose for it.
  ///
  /// 38.4 is a cap height, not a guess: Cormorant's capital measures 0.625 of
  /// the size, so 38.4 puts the cap at exactly 24 dp - the same height the word
  /// has in the frame he approved. Setting the size by eye instead would have
  /// made the word shorter than the one he picked, because a Garamond cap sits
  /// lower than a sans cap at the same size.
  static const double wordmarkSize = 38.4;

  /// Cormorant's own weight, off its variable axis. 500, not the file's default
  /// 300: at 38 in gold on navy the Light instance goes thin enough to lose its
  /// hairlines on a phone.
  static const double wordmarkWeight = 500;

  /// The tracking the approved frame was set with, and the amount put back on
  /// the start so the word stays optically centred.
  static const double tracking = 1.5;
  static const double leadIn = 1.5;
}

class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.animate = true,
    this.variant = SplashStyle.variant,
  });

  /// False in a frame harness that wants the finished screen without waiting,
  /// and in tests that hold the layout rather than the timing.
  final bool animate;

  /// The ground this screen is drawn on. The sequence is the same on both; only
  /// the paper it is set on changes.
  final SplashVariant variant;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: SplashStyle.total,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // The system's own answer to "less motion", read once: a reduced-motion
    // launch is the finished screen, not a faster version of the sequence.
    final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || !widget.animate) {
      _clock.value = 1;
    } else {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// Progress through one stage, from its first millisecond to its last.
  ///
  /// The boundaries are the specified ones; the clock runs the sequence in
  /// [SplashStyle.total], so each is scaled by the same factor. Every stage
  /// therefore keeps its share of the run and none of them is clipped.
  double _stage(int fromMs, int toMs, [Curve curve = Curves.easeOut]) {
    final double k = SplashStyle.total.inMilliseconds /
        SplashStyle.spec.inMilliseconds;
    final double at = _clock.value * SplashStyle.total.inMilliseconds;
    final double t = (at - fromMs * k) / ((toMs - fromMs) * k);
    return curve.transform(t.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final bool navy = widget.variant == SplashVariant.navy;
    // On the navy the light is the point, so the words are gold and the
    // basmala is the night ink; on paper the same marks are the page's own gold
    // and the page's own ink, and there is no lift behind them.
    final Color ground = navy ? IqraLightColors.ink : IqraLightColors.bg;
    final Color gold =
        navy ? IqraPageColors.goldNight : IqraPageColors.gold(false);
    final Color verseInk = navy ? IqraDarkColors.ink : IqraLightColors.ink;
    // The lift behind the mark: the top of the radial the screen has always had.
    const Color lift = Color(0xFF232A4E);

    return Scaffold(
      // The ground is the scaffold's own colour as well as the gradient's outer
      // stop, so the window the OS draws and the first frame agree.
      backgroundColor: ground,
      body: AnimatedBuilder(
        animation: _clock,
        builder: (BuildContext context, Widget? _) {
          final double glow = _stage(SplashStyle.glowFrom, SplashStyle.glowTo);
          final double mark = _stage(SplashStyle.markFrom, SplashStyle.markTo,
              Curves.easeOutCubic);
          final double dot = _stage(SplashStyle.dotFrom, SplashStyle.dotTo);
          final double rule = _stage(SplashStyle.ruleFrom, SplashStyle.ruleTo,
              Curves.easeInOutCubic);
          final double diamond = _stage(
              SplashStyle.diamondFrom, SplashStyle.diamondTo, Curves.easeOut);
          final double verseP = _stage(
              SplashStyle.verseFrom, SplashStyle.verseTo, Curves.easeOut);

          // The mark comes down from 0.92 and stops at 1, but not dead: it goes
          // 2% past and settles, which is what makes it read as set down rather
          // than as a zoom ending. The sine is zero at both ends of the last
          // eighth, so the two pieces join without a step.
          double markScale = 0.92 + 0.08 * mark;
          if (mark > 0.875) {
            markScale += 0.02 * math.sin((mark - 0.875) / 0.125 * math.pi);
          }
          // The dot is set into the arch: a light bounce, not a pop.
          final double dotScale = 0.6 +
              0.4 * dot +
              0.08 * math.sin(math.pi * dot.clamp(0.0, 1.0));

          return DecoratedBox(
            decoration: BoxDecoration(color: ground),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // The light: a radial lift behind the mark, so the rosette sits
                // in a pool of light rather than on flat navy. 0.75 of the
                // shortest side keeps the glow behind the mark and lets it fall
                // to the ground before it reaches the basmala.
                //
                // It comes up by lifting its own colour off the ground rather
                // than by fading a layer over it: at 0 the gradient is navy into
                // navy, which is the flat screen the OS draws, and at 1 it is the
                // approved gradient to the byte - no second layer to composite.
                if (navy)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 0.75,
                        colors: <Color>[
                          Color.lerp(ground, lift, glow)!,
                          ground,
                        ],
                      ),
                    ),
                  ),
                if (navy) ...<Widget>[
                  CustomPaint(
                    painter: _DotField(
                      ms: _clock.value * SplashStyle.total.inMilliseconds,
                      color: Colors.white,
                    ),
                  ),
                  const _Veil(),
                ],
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // The mark and its dot are two files, not one: the dot has
                      // its own stage, and a dot inside the picture cannot be set
                      // down separately. Both are 192 square with the dot in the
                      // same place, so stacking them puts it exactly where the
                      // single file had it - no measurement to keep in step.
                      Opacity(
                        // Opaque almost at once: it is arriving on the ground,
                        // not fading up out of it.
                        opacity: (mark * 4).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - mark)),
                          child: Transform.scale(
                            scale: markScale,
                            child: SizedBox(
                              width: WelcomeMetrics.mark,
                              height: WelcomeMetrics.mark,
                              child: Stack(
                                alignment: Alignment.center,
                                children: <Widget>[
                                  Image.asset(
                                    'assets/brand/app_mark_gold_arch.png',
                                    width: WelcomeMetrics.mark,
                                    height: WelcomeMetrics.mark,
                                    filterQuality: FilterQuality.medium,
                                    excludeFromSemantics: true,
                                  ),
                                  Opacity(
                                    opacity: dot,
                                    child: Transform.scale(
                                      scale: dotScale,
                                      child: Image.asset(
                                        'assets/brand/app_mark_gold_dot.png',
                                        width: WelcomeMetrics.mark,
                                        height: WelcomeMetrics.mark,
                                        filterQuality: FilterQuality.medium,
                                        excludeFromSemantics: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 4, not 24: the mark's own box carries about 21 dp of
                      // transparent ground above and below the gold, so an equal
                      // gap here would read as a hole between the mark and the
                      // word. This makes the three gaps look equal, which is what
                      // the column is meant to be.
                      const SizedBox(height: IqraSpace.s2),
                      // One letter at a time, in the face's own glyphs: the word
                      // is four Texts in a Row with the tracking as a gap between
                      // them, so each can rise and fade on its own. The lead-in
                      // is the same amount the tracking used to put after the
                      // last glyph, put back on the start.
                      // The word is set one glyph at a time so each can rise on
                      // its own; the lead-in is the amount the tracking used to
                      // put after the last letter, put back on the start. On
                      // paper it is one run of the same face, because no
                      // sequence runs on that ground.
                      if (navy)
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: SplashStyle.leadIn),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                for (int i = 0;
                                    i < SplashStyle.name.length;
                                    i++) ...<Widget>[
                                  if (i > 0)
                                    const SizedBox(width: SplashStyle.tracking),
                                  _Letter(
                                    letter: SplashStyle.name[i],
                                    gold: gold,
                                    progress: _stage(
                                      SplashStyle.wordFrom +
                                          i * SplashStyle.letterStep,
                                      SplashStyle.wordTo,
                                      Curves.easeOut,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      else
                        Text(
                          SplashStyle.name,
                          style: _wordmarkStyle(gold),
                        ),
                      const SizedBox(height: IqraSpace.s7),
                      // 1 dp of gold broken by a diamond, narrower than the
                      // basmala below it so it reads as a divider between two
                      // lines and not as a bar across the screen. The box is its
                      // final size from the first frame, so opening the line
                      // moves nothing around it.
                      SizedBox(
                        width: WelcomeMetrics.divider,
                        height: 12,
                        child: CustomPaint(
                          painter: _DiamondRule(
                            gold: gold,
                            open: rule,
                            diamond: diamond,
                          ),
                        ),
                      ),
                      const SizedBox(height: IqraSpace.s7),
                      // Quranic text belongs on the mushaf scale in the mushaf
                      // face: the scale's top step is 23, so it is 23 and not an
                      // invented size.
                      Opacity(
                        opacity: verseP,
                        child: Transform.translate(
                          offset: Offset(0, 8 * (1 - verseP)),
                          child: Text(
                            SplashStyle.verse ?? '',
                            textDirection: TextDirection.rtl,
                            maxLines: 1,
                            style: IqraMushafText.xl.copyWith(color: verseInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The field behind everything: 130 soft white points that breathe.
///
/// Opacity only - a point never moves - and the breathing stops at
/// [SplashStyle.twinkleTo] so the last frame of the sequence is a held still.
/// The points are placed from a fixed seed, so the field is the same field on
/// every launch and in the frame the owner approved.
class _DotField extends CustomPainter {
  const _DotField({required this.ms, required this.color});

  final double ms;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final math.Random r = math.Random(11);
    final double t =
        math.min(ms, SplashStyle.twinkleTo.toDouble()) / 1000.0;
    for (int i = 0; i < SplashStyle.dotCount; i++) {
      final double x = r.nextDouble() * size.width;
      final double y = r.nextDouble() * size.height;
      final double radius = 0.8 + r.nextDouble() * 1.2;
      final double base = 0.10 + r.nextDouble() * 0.18;
      final double phase = r.nextDouble() * 2 * math.pi;
      final double speed = 0.5 + r.nextDouble() * 0.7;
      final double twinkle =
          0.62 + 0.38 * math.sin(2 * math.pi * speed * t + phase);
      final double a = base * twinkle;
      canvas.drawCircle(
        Offset(x, y),
        radius * 2.1,
        Paint()
          ..color = color.withValues(alpha: a * 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      );
      canvas.drawCircle(Offset(x, y), radius,
          Paint()..color = color.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(covariant _DotField old) => old.ms != ms;
}

/// The veil over the top and bottom edges: a smooth darkening that puts the
/// content in the middle and lets the edges fall away. Drawn as two gradients
/// rather than one, so nothing banded has to be tuned.
class _Veil extends StatelessWidget {
  const _Veil();

  Widget _band(BuildContext context, bool top) => Container(
        height: MediaQuery.sizeOf(context).height * SplashStyle.veilShare,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: <Color>[
              Colors.black.withValues(alpha: SplashStyle.veilStrength),
              Colors.black.withValues(alpha: SplashStyle.veilStrength * 0.55),
              Colors.black.withValues(alpha: 0.0),
            ],
            stops: const <double>[0.0, 0.45, 1.0],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
        children: <Widget>[
          _band(context, true),
          const Spacer(),
          _band(context, false),
        ],
      );
}

/// One glyph of the wordmark, with the tracking of the set word and the rise of
/// the sequence. Laid out at its final position from the first frame, so the
/// letters do not push each other as they arrive.
class _Letter extends StatelessWidget {
  const _Letter({
    required this.letter,
    required this.gold,
    required this.progress,
  });

  final String letter;
  final Color gold;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - progress)),
        child: Text(letter, style: _wordmarkStyle(gold)),
      ),
    );
  }
}

/// The wordmark's own style: the face the owner chose, at the size that puts
/// its cap at the height of the approved frame, in the ground's gold.
TextStyle _wordmarkStyle(Color gold) => IqraType.hero
    .style(color: gold, family: IqraFonts.wordmark)
    .copyWith(
      fontSize: SplashStyle.wordmarkSize,
      fontWeight: FontWeight.w500,
      fontVariations: const <FontVariation>[
        FontVariation('wght', SplashStyle.wordmarkWeight),
      ],
      letterSpacing: 0,
    );

/// The rule under the wordmark: a 1 dp gold hairline with a small diamond set
/// in its middle. Drawn rather than composed from boxes so the diamond and the
/// line share one edge exactly, at any width.
///
/// `open` is how far the hairline has travelled out from the middle, `diamond`
/// how much of the diamond is there; both are 1 on the finished screen.
class _DiamondRule extends CustomPainter {
  const _DiamondRule({
    required this.gold,
    this.open = 1,
    this.diamond = 1,
  });

  final Color gold;
  final double open;
  final double diamond;

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height / 2;
    final double mid = size.width / 2;
    final Paint line = Paint()
      ..color = gold.withAlpha(120)
      ..strokeWidth = 1;
    if (open > 0) {
      final double reach = (mid - 8) * open;
      canvas.drawLine(Offset(mid - reach, y), Offset(mid, y), line);
      canvas.drawLine(Offset(mid, y), Offset(mid + reach, y), line);
    }
    if (diamond > 0) {
      final double r = 4 * diamond;
      final Path d = Path()
        ..moveTo(mid, y - r)
        ..lineTo(mid + r, y)
        ..lineTo(mid, y + r)
        ..lineTo(mid - r, y)
        ..close();
      canvas.drawPath(d, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(covariant _DiamondRule old) =>
      old.gold != gold || old.open != open || old.diamond != diamond;
}

/// The launch screen, then the walkthrough on a fresh install, then the app.
///
/// The walkthrough writes its own flag before it draws, so this can only ever
/// show it once, and nothing waits on that flag afterwards.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key, this.app = const RootShell()});

  /// What the gate opens onto once the launch screen and the walkthrough are
  /// done. A parameter so a test can watch the gate decide without standing up
  /// the whole app behind it.
  final Widget app;

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  /// The task was taken out of the recents before this launch. The owner's rule,
  /// 31 December: «لو هو في الخلفية ما يفتحش السبلاش، يفتح آخر حاجة أنا كنت موجود
  /// فيها. لكن لو أنا شلته من الخلفية طبيعي إن هو يبدأ من أول وجديد — يفتح السبلاش
  /// أول مرة بعد كده يفتح على الرئيسية. لكن لو أنا حطيته في الخلفية يحفظ أنا واقف
  /// فين».
  ///
  /// Read once, at the one moment it can mean anything, and cleared as it is
  /// read: one removal is one launch screen, never two.
  late final bool _removed = LaunchState.take();

  late bool _welcome = !Settings.instance.welcomeSeen;

  /// The language question comes before the walkthrough, and only on a first
  /// launch: a welcome already seen, a language already stored or answered, or a
  /// restored backup all mean this phone has answered it before.
  late bool _lang = !Settings.instance.welcomeSeen &&
      !Settings.instance.languageChosen &&
      !Settings.instance.languageStored;
  late bool _splash = _removed || _welcome;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    if (_removed) {
      // A removed task starts from the beginning: the main tab, not the one he
      // was last on.
      RootShell.tab.value = 0;
    } else {
      // A launch that followed a backgrounded app comes back to the tab he left
      // instead of starting on the main tab. What was open inside that tab puts
      // itself back from settings - the mushaf opens at the page he stopped on -
      // so the tab is the one thing the app has to restore itself.
      RootShell.tab.value = Settings.instance.lastTab;
    }
    if (_splash) _startSplash();
  }

  void _startSplash() {
    _hold?.cancel();
    _splash = true;
    _hold = Timer(SplashStyle.total, () {
      if (mounted) setState(() => _splash = false);
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_splash) return const SplashPage();
    if (_lang) {
      return LanguagePage(onDone: () => setState(() => _lang = false));
    }
    if (!_welcome) return widget.app;
    return WelcomePage(onStart: () => setState(() => _welcome = false));
  }
}
