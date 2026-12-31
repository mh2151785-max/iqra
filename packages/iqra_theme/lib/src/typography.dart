// IQRA / Midad typography.
//
// Two families only:
//   * IBM Plex Sans Arabic  - interface (SIL OFL 1.1, see assets/licenses/OFL-*.txt)
//   * Uthmani Hafs (KFGQPC) - mushaf text. Not an OFL: the King Fahd
//                             Complex's own EULA travels with the file, is
//                             reproduced in full on the licences screen, and
//                             the file ships unmodified (sha256 a0636e68...3a).
//
// Arabic rules baked in here:
//   * letterSpacing is 0 everywhere except the 11 sp tab label (0.2), because
//     tracking breaks the joined Arabic baseline.
//   * line heights are multipliers of the font size, not fixed values, so the
//     harakat above and below the line keep their clearance at every size.
//   * the mushaf never uses a weight above w400: the Hafs face has one weight
//     and faux-bold smears the marks.
import 'package:flutter/material.dart';

import 'tokens.dart';

TextStyle _style(TypeStep step, {Color? color, String family = IqraFonts.ui}) {
  return step.style(color: color, family: family);
}

/// The interface TextTheme. Colours are left null so that ThemeData applies
/// the scheme's onSurface to them; override per context when needed.
TextTheme iqraTextTheme() {
  return TextTheme(
    displayLarge: _style(IqraType.hero),
    displayMedium: _style(IqraType.display),
    displaySmall: _style(IqraType.h1),
    headlineLarge: _style(IqraType.h1),
    headlineMedium: _style(IqraType.h2),
    headlineSmall: _style(IqraType.h3),
    titleLarge: _style(IqraType.h3),
    titleMedium: _style(IqraType.bodyStrong),
    titleSmall: _style(IqraType.label),
    bodyLarge: _style(IqraType.bodyL),
    bodyMedium: _style(IqraType.body),
    bodySmall: _style(IqraType.caption),
    labelLarge: _style(IqraType.label),
    labelMedium: _style(IqraType.caption),
    labelSmall: _style(IqraType.micro),
  );
}

/// Mushaf type, set in the King Fahd Complex's Uthmani Hafs face.
///
/// Sizes below 23 sp fit a full 604-page mushaf page on a 390 x 844 dp phone
/// without scrolling; from 23 sp up the reader scrolls the page vertically.
abstract final class IqraMushafText {
  static TextStyle get fit => IqraMushafType.mushafFit.style(family: IqraFonts.mushaf);
  static TextStyle get s => IqraMushafType.mushafS.style(family: IqraFonts.mushaf);
  static TextStyle get m => IqraMushafType.mushafM.style(family: IqraFonts.mushaf);
  static TextStyle get l => IqraMushafType.mushafL.style(family: IqraFonts.mushaf);
  static TextStyle get xl => IqraMushafType.mushafXL.style(family: IqraFonts.mushaf);

  /// The five steps in reading order, for the size selector in the reader.
  static const List<TypeStep> steps = <TypeStep>[
    // Three steps, not five: five were not felt. Small is the size the app
    // already shipped as its default (18.7), so no page gets smaller; large is
    // the largest the reader has ever offered (27.8).
    IqraMushafType.mushafFit,
    IqraMushafType.mushafM,
    IqraMushafType.mushafXL,
  ];

  /// The mushaf's glyph size for a page whose content box is [width] dp wide,
  /// at the reader's chosen step.
  ///
  /// The fit size is not a constant and not a breakpoint table: it is the line
  /// through three measured points - the largest size at which every one of the
  /// 604 printed pages still reaches its own legibility floor of 1.5 x the glyph
  /// at 304, 332 and 356 dp of content width (15.5, 17.0 and 19.0 sp). A phone
  /// we have never seen gets the value on that line for its own width, so the
  /// text is as large as its screen allows and never smaller than the narrowest
  /// measured phone.
  static TextStyle fittedFor(double width,
      {int step = 0, Color? color}) {
    final double w = width.clamp(304.0, 356.0);
    final double fit = 15.5 + (w - 304.0) * (19.0 - 15.5) / 52.0;
    final double factor = steps[step.clamp(0, steps.length - 1)].size / steps.first.size;
    return steps.first
        .style(color: color, family: IqraFonts.mushaf)
        .copyWith(fontSize: fit * factor, height: 1.9);
  }

  static TextStyle at(int index, {Color? color}) =>
      steps[index.clamp(0, steps.length - 1)].style(color: color, family: IqraFonts.mushaf);
}

/// Long-form reading styles used by tafsir, adhkar and hadith bodies.
///
/// [measure] is the maximum line length in logical pixels (about 34 Arabic
/// characters at 16 sp); wider than that and the eye loses the line on return.
abstract final class IqraReading {
  static const double measure = 360;
  static const double paragraphGap = IqraSpace.s5;

  static TextStyle body(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyLarge!
      .copyWith(height: IqraType.bodyL.height, letterSpacing: 0);

  static TextStyle bodyStrong(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyLarge!
      .copyWith(height: IqraType.bodyL.height, fontWeight: FontWeight.w600);
}
