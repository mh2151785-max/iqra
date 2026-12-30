// IQRA / Midad design language, version 1.1.0.
//
// This file is the single source of truth for the design language and is
// maintained by hand. It used to carry a header claiming it was generated from
// tokens/tokens.json by tokens/gen_tokens.py; neither of those files is in the
// repository, so the claim was removed rather than left to mislead: the next
// person to run a generator that does not exist would have deleted the half
// steps and the card radius and nothing would have failed until a frame looked
// wrong. If a generator is ever written, it must read this file's values.
import 'package:flutter/widgets.dart';

/// One step of the type scale: size in logical pixels, line-height multiplier,
/// weight, and letter tracking in logical pixels.
@immutable
class TypeStep {
  const TypeStep({
    required this.size,
    required this.height,
    required this.weight,
    this.tracking = 0,
  });
  final double size;
  final double height;
  final FontWeight weight;
  final double tracking;
  TextStyle style({Color? color, String? family}) => TextStyle(
        fontSize: size,
        height: height,
        fontWeight: weight,
        letterSpacing: tracking,
        color: color,
        fontFamily: family,
      );
}

/// Light-scheme colours. Every value is audited in tokens/contrast.md.
abstract final class IqraLightColors {
  static const Color bg = Color(0xFFF3F2F7);
  static const Color bgElevated = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSunken = Color(0xFFE8EAF1);
  static const Color surfaceRaised = Color(0xFFFFFFFF);
  static const Color surfaceInverse = Color(0xFF171A2C);
  static const Color hairline = Color(0xFFE1E3EC);
  static const Color borderControl = Color(0xFF82889F);
  static const Color borderControlStrong = Color(0xFF5F657E);
  static const Color ink = Color(0xFF14172B);
  static const Color inkSecondary = Color(0xFF494D62);
  static const Color inkTertiary = Color(0xFF63677C);
  static const Color inkDisabled = Color(0xFFA0A4B6);
  static const Color inkInverse = Color(0xFFF6F7FB);
  static const Color primary = Color(0xFF2E3478);
  static const Color primaryPressed = Color(0xFF242960);
  static const Color primaryContainer = Color(0xFFE2E4F6);
  static const Color onPrimaryContainer = Color(0xFF1A1E4C);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFA2442B);
  /// The prayer states, moved off the accent and the primary so a person can
  /// tell them apart at reading size: the next prayer at #2E3478 against the
  /// ordinary row ink #14172B was 1.58:1, which is the same colour twice.
  static const Color nextMark = Color(0xFF5A67C4);
  static const Color currentMark = Color(0xFF8E3A22);
  static const Color accentPressed = Color(0xFF863620);
  static const Color accentContainer = Color(0xFFF9E4DB);
  static const Color onAccentContainer = Color(0xFF5A2114);
  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color nile = Color(0xFF1C6577);
  static const Color success = Color(0xFF276247);
  static const Color warning = Color(0xFF7A5200);
  static const Color error = Color(0xFF9E241C);
  static const Color errorContainer = Color(0xFFFBE3E1);
  static const Color onErrorContainer = Color(0xFF5C110C);
  static const Color successContainer = Color(0xFFDFEEE5);
  static const Color warningContainer = Color(0xFFF6EACF);
}

/// Dark-scheme colours.
abstract final class IqraDarkColors {
  static const Color bg = Color(0xFF090B12);
  static const Color bgElevated = Color(0xFF12141F);
  static const Color surface = Color(0xFF12141F);
  // A well has to be seen. This was #06080E, darker than the page it sits on
  // (#090B12), so every recessed container in the dark theme - the sound-mode
  // strip, the dhikr wells, the switch tracks, the input fills - drew a shape
  // the eye could not find, while the same shapes read clearly in the light
  // theme (owner, 31 December: «في الوضع الليلي مفيش كارت ورا الاختيارات»).
  // One step up from the page, one step down from a card's raised face.
  static const Color surfaceSunken = Color(0xFF151A26);
  static const Color surfaceRaised = Color(0xFF191D2B);
  static const Color surfaceInverse = Color(0xFFEDEFF7);
  static const Color hairline = Color(0xFF232838);
  static const Color borderControl = Color(0xFF646D8C);
  static const Color borderControlStrong = Color(0xFF828BA8);
  static const Color ink = Color(0xFFE9EBF4);
  static const Color inkSecondary = Color(0xFFA8AEC4);
  static const Color inkTertiary = Color(0xFF868CA4);
  static const Color inkDisabled = Color(0xFF5A6076);
  static const Color inkInverse = Color(0xFF12141F);
  static const Color primary = Color(0xFFB3B8F4);
  static const Color primaryPressed = Color(0xFFC8CCF8);
  static const Color primaryContainer = Color(0xFF232858);
  static const Color onPrimaryContainer = Color(0xFFDEE1FC);
  static const Color onPrimary = Color(0xFF12142E);
  static const Color accent = Color(0xFFF0A184);
  /// See the light note: #B3B8F4 against the dark row ink #E9EBF4 was 1.59:1.
  static const Color nextMark = Color(0xFF6F79E0);
  static const Color currentMark = Color(0xFFD97F5E);
  static const Color accentPressed = Color(0xFFF5B8A2);
  static const Color accentContainer = Color(0xFF3A1C14);
  static const Color onAccentContainer = Color(0xFFF8D9CD);
  static const Color onAccent = Color(0xFF2A0F08);
  static const Color nile = Color(0xFF84C9D8);
  static const Color success = Color(0xFF74C79B);
  static const Color warning = Color(0xFFE7B45F);
  static const Color error = Color(0xFFF3A09A);
  static const Color errorContainer = Color(0xFF3D1512);
  static const Color onErrorContainer = Color(0xFFFBD9D6);
  static const Color successContainer = Color(0xFF12291E);
  static const Color warningContainer = Color(0xFF2B2110);
}

/// Mushaf page tones. Independent of the app theme: a reader may keep a night
/// app theme with a paper page, or the reverse.
abstract final class IqraPageColors {
  static const Color paperPage = Color(0xFFFBFAF6);
  static const Color paperInk = Color(0xFF17161C);
  static const Color paperRule = Color(0xFFDCD8CC);
  static const Color paperMarker = Color(0xFFA2442B);
  static const Color sandPage = Color(0xFFF1E7D2);
  static const Color sandInk = Color(0xFF1D1A14);
  static const Color sandRule = Color(0xFFD3C4A6);
  static const Color sandMarker = Color(0xFF8E3A23);
  /// The app's gold, used where the print's own mark belongs: the ayah
  /// medallions, the hairline under a section header, and the khatma progress.
  /// Two values, not one, because the page tones run from cream to near-black:
  /// [goldLight] measures 5.55:1 on the paper page and 4.72:1 on the sand page,
  /// [goldNight] 8.19:1 on the night page. The logo's own #C7A44D is 2.27:1 on
  /// cream - beautiful on a launcher tile, unreadable around a small number.
  static const Color goldLight = Color(0xFF7F6118);
  static const Color goldNight = Color(0xFFC7A44D);

  /// The wash behind gold text: a badge, a chip, a highlighted row. It is the
  /// gold's own container, built the way the accent's container is - the ground
  /// of the light theme, not a second accent colour. [goldLight] on
  /// [goldContainerLight] measures 4.88:1 and [goldNight] on
  /// [goldContainerDark] 6.63:1, so the words stay readable inside the wash.
  static const Color goldContainerLight = Color(0xFFF4EBD6);
  static const Color goldContainerDark = Color(0xFF2A2210);

  /// Gold for a page tone, chosen by the tone's own ground.
  static Color goldFor(Color page) =>
      page.computeLuminance() < 0.35 ? goldNight : goldLight;

  /// Gold for a dark ground or a light one, when the caller already knows the
  /// brightness and has no page colour to measure.
  static Color gold(bool dark) => dark ? goldNight : goldLight;

  /// An edge for a filled card, chosen by what it sits on.
  ///
  /// A card whose fill is close to the page behind it has no shape: in the dark
  /// theme the night mushaf page (#0B0D12) against the app's own ground
  /// (#090B12) measures 1.02:1, and the owner saw exactly that on 29 December:
  /// «كارت «ليل» تقريبًا مش باين. لونه قريب جدًا من خلفية الصفحة، فالكارت بيدوب
  /// ومش بتبان حدوده». The fill stays as it is - it is the paper the card
  /// stands for - and the edge is lifted until the card reads as a card again:
  /// white at 22% on a dark ground, black at 15% on a light one, which puts the
  /// boundary at roughly 1.7:1 either way, quiet but unmistakable.
  static Color edgeOn(Color fill, Color ground, Color fallback) {
    final double a = fill.computeLuminance();
    final double b = ground.computeLuminance();
    final double hi = a > b ? a : b;
    final double lo = a > b ? b : a;
    if ((hi + 0.05) / (lo + 0.05) >= 1.45) return fallback;
    return b < 0.35 ? const Color(0x38FFFFFF) : const Color(0x26000000);
  }

  static const Color nightPage = Color(0xFF0B0D12);
  static const Color nightInk = Color(0xFFE7E3D9);
  static const Color nightRule = Color(0xFF262B36);
  static const Color nightMarker = Color(0xFFF0A184);
}

/// UI type scale, set in IBM Plex Sans Arabic (SIL OFL 1.1).
abstract final class IqraType {
  static const TypeStep hero =
      TypeStep(size: 30, height: 1.3, weight: FontWeight.w700, tracking: 0);
  static const TypeStep display =
      TypeStep(size: 26, height: 1.35, weight: FontWeight.w700, tracking: 0);
  static const TypeStep h1 =
      TypeStep(size: 22, height: 1.4, weight: FontWeight.w600, tracking: 0);
  static const TypeStep h2 =
      TypeStep(size: 19, height: 1.45, weight: FontWeight.w600, tracking: 0);
  static const TypeStep h3 =
      TypeStep(size: 17, height: 1.5, weight: FontWeight.w600, tracking: 0);

  /// The reading size between h3 and h2: more than body, less than a heading.
  /// It was a literal eighteen in four places before it was named.
  static const TypeStep subtitle =
      TypeStep(size: 18, height: 1.55, weight: FontWeight.w400);
  static const TypeStep bodyL =
      TypeStep(size: 16, height: 1.65, weight: FontWeight.w400, tracking: 0);
  static const TypeStep body =
      TypeStep(size: 15, height: 1.6, weight: FontWeight.w400, tracking: 0);
  static const TypeStep bodyStrong =
      TypeStep(size: 15, height: 1.6, weight: FontWeight.w500, tracking: 0);
  static const TypeStep label =
      TypeStep(size: 13, height: 1.45, weight: FontWeight.w500, tracking: 0);
  static const TypeStep caption =
      TypeStep(size: 12, height: 1.5, weight: FontWeight.w400, tracking: 0);
  static const TypeStep micro =
      TypeStep(size: 11, height: 1.35, weight: FontWeight.w500, tracking: 0.2);
}

/// Mushaf type scale, set in Iqra Naskh (a subset of Scheherazade New, SIL OFL 1.1). Height 1.9 is the
/// tightest that keeps the harakat and the waqf marks off the line above (the
/// face's own box is 2.04 em, so there is no room to trade height for size).
///
/// Mushaf type steps.
///
/// What the reader does with the chosen step, measured rather than assumed: it
/// lays the page out at that size in the reader's real content box - 332 x 702
/// dp on a 390 x 844 phone, the ClipRect inside the page card - absorbs up to
/// 2 dp of overflow into the frame's own bottom padding, and past that scrolls
/// the page inside its own frame. It never re-paginates and never shrinks a
/// page, because a page whose ayahs moved is a broken mushaf and a size that
/// changes behind the control makes the control lie.
///
/// At the shipping step nothing scrolls: all 604 pages fit the real box. The
/// "7 pages scroll" this file used to carry was measured in a 300 x 621 box
/// that is 10% narrower and 12% shorter than the phone's, and it was never
/// true of the reader. Fill is the price of the densest pages, not of the
/// median: median fill 58.2% at 15 sp, minimum 31.0%, maximum 95.3%.
abstract final class IqraMushafType {
  /// The one glyph size for the whole mushaf, chosen by measuring every one of
  /// the 604 printed pages with the face that is actually shipped (KFGQPC Hafs,
  /// which is wider than the Naskh face it replaced). At 360 dp the widest
  /// content box is 304 x 557: 13 fits every page with room, 13.5 overflows
  /// three (page 591 the worst, by 40 dp). At 390 dp the same measurement
  /// allows 14.5, but the glyph size is one value for the whole mushaf, so the
  /// narrow phone sets it. See test/mushaf_fit_all_test.dart.
  static const TypeStep mushafFit =
      TypeStep(size: 18.7, height: 1.9, weight: FontWeight.w400, tracking: 0);
  static const TypeStep mushafS =
      TypeStep(size: 20.0, height: 1.9, weight: FontWeight.w400, tracking: 0);
  static const TypeStep mushafM =
      TypeStep(size: 22.0, height: 1.9, weight: FontWeight.w400, tracking: 0);
  static const TypeStep mushafL =
      TypeStep(size: 25.4, height: 1.9, weight: FontWeight.w400, tracking: 0);
  static const TypeStep mushafXL =
      TypeStep(size: 27.8, height: 1.9, weight: FontWeight.w400, tracking: 0);
}

abstract final class IqraSpace {
  static const double s0 = 0;
  static const double s1 = 2;
  static const double s2 = 4;
  // Half steps. A value used ten times across the app is a step the scale
  // forgot, not an accident: 6 sits between 4 and 8, 10 between 8 and 12, 14
  // between 12 and 16. Adding them is cheaper than moving forty places by 2dp
  // and calling the result consistency.
  static const double s2h = 6;
  static const double s3 = 8;
  static const double s3h = 10;
  static const double s4 = 12;
  static const double s4h = 14;
  static const double s5 = 16;
  static const double s6 = 20;
  static const double s7 = 24;
  static const double s8 = 32;
  static const double s9 = 40;
  static const double s10 = 56;
  static const double s11 = 72;
}

abstract final class IqraRadius {
  static const double rXs = 6;
  static const double rSm = 10;

  /// The card corner used by the list and panel surfaces, between rSm and rMd.
  /// It was a literal twelve in seven places before it was named.
  static const double rCard = 12;
  static const double rMd = 14;
  static const double rLg = 20;
  static const double rXl = 28;
  static const double rPill = 999;
}

abstract final class IqraDuration {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration enter = Duration(milliseconds: 280);
  static const Duration page = Duration(milliseconds: 320);
  static const Duration ambient = Duration(milliseconds: 600);
}

abstract final class IqraEasing {
  static const Curve standard = Cubic(0.2, 0, 0, 1);
  static const Curve decelerate = Cubic(0, 0, 0, 1);
  static const Curve accelerate = Cubic(0.3, 0, 1, 1);
  static const Curve overshoot = Cubic(0.34, 1.56, 0.64, 1);
}

/// Font families registered in pubspec.yaml.
abstract final class IqraFonts {
  /// IBM Plex Sans Arabic. The files were once named Tajawal, which is a
  /// different typeface by a different foundry; the family now carries the
  /// name the font actually has, and its OFL ships with it.
  static const String ui = 'IBMPlexSansArabic';
  /// KFGQPC HAFS Uthmanic Script - the King Fahd Complex face the Madinah
  /// mushaf is printed in, from the Quran Foundation's own distribution.
  /// Shipped whole and unmodified (242,368 bytes, sha256 a0636e68...): the
  /// publisher's terms do not allow a subset or an edited glyph, so this file
  /// is never trimmed, never renamed and never merged with another.
  ///
  /// It replaces a subset of Scheherazade New, which drew a final ى as a bare
  /// stroke indistinguishable from an alef: «أَدْرَىٰكَ» read as «أدراك», and
  /// with it every word in the mushaf carrying a final ى. The text was always
  /// right; the face was not the mushaf's face.
  static const String mushaf = 'UthmanicHafs';
  /// Cormorant Garamond - the launch screen's wordmark, and nothing else.
  ///
  /// Not a UI face: it is a high-contrast Garamond, chosen for one word in
  /// gold on navy. It is a variable font, so its weight is set with
  /// `fontVariations` rather than by declaring a file per weight.
  static const String wordmark = 'CormorantGaramond';
}
