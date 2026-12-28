// IQRA / Midad theme extensions.
//
// Material's ColorScheme has no slot for the things this app needs: hairlines
// that are decorative rather than structural, three ranks of ink, prayer states,
// and the mushaf page tones, which are deliberately independent of the app theme.
// They travel through ThemeData.extensions so every widget reads one source.
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Semantic colour ranks that Material does not name.
@immutable
class IqraPalette extends ThemeExtension<IqraPalette> {
  const IqraPalette({
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.inkDisabled,
    required this.surface,
    required this.surfaceSunken,
    required this.surfaceRaised,
    required this.hairline,
    required this.borderControl,
    required this.borderControlStrong,
    required this.accent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.nile,
    required this.success,
    required this.warning,
    required this.error,
    required this.successContainer,
    required this.warningContainer,
    required this.errorContainer,
    required this.heroAlertContainer,
    required this.onHeroAlert,
    required this.heroFill,
    required this.heroInk,
    required this.heroMuted,
    required this.heroTrack,
    required this.heroProgress,
    required this.prayerCurrent,
    required this.prayerNext,
    required this.currentMark,
    required this.nextMark,
    required this.prayerPast,
    required this.scrim,
    required this.shadowSoft,
    required this.shadowLifted,
  });

  final Color ink;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color inkDisabled;
  final Color surface;
  final Color surfaceSunken;
  final Color surfaceRaised;
  final Color hairline;
  final Color borderControl;
  final Color borderControlStrong;
  final Color accent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color nile;
  final Color success;
  final Color warning;
  final Color error;
  final Color successContainer;
  final Color warningContainer;
  final Color errorContainer;

  /// An alert shown on the hero card, which is navy in both themes: the chip
  /// behind it and the text on that chip. A real pair from the palette's error
  /// family rather than one value and a guess - the ordinary error red is not
  /// legible on navy, and a tint invented for the occasion is how a palette
  /// stops being a palette.
  final Color heroAlertContainer;
  final Color onHeroAlert;

  /// The next-prayer card is the one full-bleed brand surface in the app.
  final Color heroFill;
  final Color heroInk;
  final Color heroMuted;
  final Color heroTrack;
  final Color heroProgress;

  final Color prayerCurrent;
  final Color prayerNext;

  /// The window we are in, and the one coming: the prayer table and the home
  /// strip both mark their state with these two and with a non-colour cue.
  final Color currentMark;
  final Color nextMark;

  final Color prayerPast;
  final Color scrim;
  final Color shadowSoft;
  final Color shadowLifted;

  static const IqraPalette light = IqraPalette(
    ink: IqraLightColors.ink,
    inkSecondary: IqraLightColors.inkSecondary,
    inkTertiary: IqraLightColors.inkTertiary,
    inkDisabled: IqraLightColors.inkDisabled,
    surface: IqraLightColors.surface,
    surfaceSunken: IqraLightColors.surfaceSunken,
    surfaceRaised: IqraLightColors.surfaceRaised,
    hairline: IqraLightColors.hairline,
    borderControl: IqraLightColors.borderControl,
    borderControlStrong: IqraLightColors.borderControlStrong,
    accent: IqraLightColors.accent,
    accentContainer: IqraLightColors.accentContainer,
    onAccentContainer: IqraLightColors.onAccentContainer,
    nile: IqraLightColors.nile,
    success: IqraLightColors.success,
    warning: IqraLightColors.warning,
    error: IqraLightColors.error,
    successContainer: IqraLightColors.successContainer,
    warningContainer: IqraLightColors.warningContainer,
    errorContainer: IqraLightColors.errorContainer,
    heroAlertContainer: IqraLightColors.errorContainer,
    onHeroAlert: IqraLightColors.onErrorContainer,
    heroFill: IqraLightColors.primary,
    heroInk: IqraLightColors.onPrimary,
    heroMuted: Color(0xBDFFFFFF),
    heroTrack: Color(0x2EFFFFFF),
    heroProgress: Color(0xFFF0A184),
    prayerCurrent: IqraLightColors.accent,
    prayerNext: IqraLightColors.primary,
    currentMark: IqraLightColors.currentMark,
    nextMark: IqraLightColors.nextMark,
    prayerPast: IqraLightColors.inkTertiary,
    scrim: Color(0x9914172B),
    shadowSoft: Color(0x0F14172B),
    shadowLifted: Color(0x1F14172B),
  );

  static const IqraPalette dark = IqraPalette(
    ink: IqraDarkColors.ink,
    inkSecondary: IqraDarkColors.inkSecondary,
    inkTertiary: IqraDarkColors.inkTertiary,
    inkDisabled: IqraDarkColors.inkDisabled,
    surface: IqraDarkColors.surface,
    surfaceSunken: IqraDarkColors.surfaceSunken,
    surfaceRaised: IqraDarkColors.surfaceRaised,
    hairline: IqraDarkColors.hairline,
    borderControl: IqraDarkColors.borderControl,
    borderControlStrong: IqraDarkColors.borderControlStrong,
    accent: IqraDarkColors.accent,
    accentContainer: IqraDarkColors.accentContainer,
    onAccentContainer: IqraDarkColors.onAccentContainer,
    nile: IqraDarkColors.nile,
    success: IqraDarkColors.success,
    warning: IqraDarkColors.warning,
    error: IqraDarkColors.error,
    successContainer: IqraDarkColors.successContainer,
    warningContainer: IqraDarkColors.warningContainer,
    errorContainer: IqraDarkColors.errorContainer,
    heroAlertContainer: IqraLightColors.errorContainer,
    onHeroAlert: IqraLightColors.onErrorContainer,
    heroFill: IqraDarkColors.primaryContainer,
    heroInk: IqraDarkColors.onPrimaryContainer,
    heroMuted: Color(0xA8DEE1FC),
    heroTrack: Color(0x24DEE1FC),
    heroProgress: Color(0xFFF0A184),
    prayerCurrent: IqraDarkColors.accent,
    prayerNext: IqraDarkColors.primary,
    currentMark: IqraDarkColors.currentMark,
    nextMark: IqraDarkColors.nextMark,
    prayerPast: IqraDarkColors.inkTertiary,
    scrim: Color(0xB3000000),
    shadowSoft: Color(0x33000000),
    shadowLifted: Color(0x66000000),
  );

  @override
  IqraPalette copyWith({
    Color? ink,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? inkDisabled,
    Color? surface,
    Color? surfaceSunken,
    Color? surfaceRaised,
    Color? hairline,
    Color? borderControl,
    Color? borderControlStrong,
    Color? accent,
    Color? accentContainer,
    Color? onAccentContainer,
    Color? nile,
    Color? success,
    Color? warning,
    Color? error,
    Color? successContainer,
    Color? warningContainer,
    Color? errorContainer,
    Color? heroAlertContainer,
    Color? onHeroAlert,
    Color? heroFill,
    Color? heroInk,
    Color? heroMuted,
    Color? heroTrack,
    Color? heroProgress,
    Color? prayerCurrent,
    Color? prayerNext,
    Color? currentMark,
    Color? nextMark,
    Color? prayerPast,
    Color? scrim,
    Color? shadowSoft,
    Color? shadowLifted,
  }) {
    return IqraPalette(
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkTertiary: inkTertiary ?? this.inkTertiary,
      inkDisabled: inkDisabled ?? this.inkDisabled,
      surface: surface ?? this.surface,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      hairline: hairline ?? this.hairline,
      borderControl: borderControl ?? this.borderControl,
      borderControlStrong: borderControlStrong ?? this.borderControlStrong,
      accent: accent ?? this.accent,
      accentContainer: accentContainer ?? this.accentContainer,
      onAccentContainer: onAccentContainer ?? this.onAccentContainer,
      nile: nile ?? this.nile,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      successContainer: successContainer ?? this.successContainer,
      warningContainer: warningContainer ?? this.warningContainer,
      errorContainer: errorContainer ?? this.errorContainer,
      heroAlertContainer: heroAlertContainer ?? this.heroAlertContainer,
      onHeroAlert: onHeroAlert ?? this.onHeroAlert,
      heroFill: heroFill ?? this.heroFill,
      heroInk: heroInk ?? this.heroInk,
      heroMuted: heroMuted ?? this.heroMuted,
      heroTrack: heroTrack ?? this.heroTrack,
      heroProgress: heroProgress ?? this.heroProgress,
      prayerCurrent: prayerCurrent ?? this.prayerCurrent,
      prayerNext: prayerNext ?? this.prayerNext,
      currentMark: currentMark ?? this.currentMark,
      nextMark: nextMark ?? this.nextMark,
      prayerPast: prayerPast ?? this.prayerPast,
      scrim: scrim ?? this.scrim,
      shadowSoft: shadowSoft ?? this.shadowSoft,
      shadowLifted: shadowLifted ?? this.shadowLifted,
    );
  }

  @override
  IqraPalette lerp(covariant ThemeExtension<IqraPalette>? other, double t) {
    if (other is! IqraPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return IqraPalette(
      ink: mix(ink, other.ink),
      inkSecondary: mix(inkSecondary, other.inkSecondary),
      inkTertiary: mix(inkTertiary, other.inkTertiary),
      inkDisabled: mix(inkDisabled, other.inkDisabled),
      surface: mix(surface, other.surface),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      hairline: mix(hairline, other.hairline),
      borderControl: mix(borderControl, other.borderControl),
      borderControlStrong: mix(borderControlStrong, other.borderControlStrong),
      accent: mix(accent, other.accent),
      accentContainer: mix(accentContainer, other.accentContainer),
      onAccentContainer: mix(onAccentContainer, other.onAccentContainer),
      nile: mix(nile, other.nile),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
      successContainer: mix(successContainer, other.successContainer),
      warningContainer: mix(warningContainer, other.warningContainer),
      errorContainer: mix(errorContainer, other.errorContainer),
      heroAlertContainer: mix(heroAlertContainer, other.heroAlertContainer),
      onHeroAlert: mix(onHeroAlert, other.onHeroAlert),
      heroFill: mix(heroFill, other.heroFill),
      heroInk: mix(heroInk, other.heroInk),
      heroMuted: mix(heroMuted, other.heroMuted),
      heroTrack: mix(heroTrack, other.heroTrack),
      heroProgress: mix(heroProgress, other.heroProgress),
      prayerCurrent: mix(prayerCurrent, other.prayerCurrent),
      prayerNext: mix(prayerNext, other.prayerNext),
      currentMark: mix(currentMark, other.currentMark),
      nextMark: mix(nextMark, other.nextMark),
      prayerPast: mix(prayerPast, other.prayerPast),
      scrim: mix(scrim, other.scrim),
      shadowSoft: mix(shadowSoft, other.shadowSoft),
      shadowLifted: mix(shadowLifted, other.shadowLifted),
    );
  }
}

/// The mushaf page tone. Stored per reader, not per theme: a man may keep the
/// app in dark mode and read on a paper page, or the reverse.
@immutable
class IqraPageTone extends ThemeExtension<IqraPageTone> {
  const IqraPageTone({
    required this.name,
    required this.page,
    required this.ink,
    required this.rule,
    required this.marker,
    required this.playingWash,
    required this.selectionWash,
  });

  /// Stable identifier persisted in user settings: paper | sand | night.
  final String name;
  final Color page;
  final Color ink;
  final Color rule;
  final Color marker;
  final Color playingWash;
  final Color selectionWash;

  static const IqraPageTone paper = IqraPageTone(
    name: 'paper',
    page: IqraPageColors.paperPage,
    ink: IqraPageColors.paperInk,
    rule: IqraPageColors.paperRule,
    marker: IqraPageColors.paperMarker,
    playingWash: Color(0x0DA2442B),
    selectionWash: Color(0x1FA2442B),
  );

  static const IqraPageTone sand = IqraPageTone(
    name: 'sand',
    page: IqraPageColors.sandPage,
    ink: IqraPageColors.sandInk,
    rule: IqraPageColors.sandRule,
    marker: IqraPageColors.sandMarker,
    playingWash: Color(0x128E3A23),
    selectionWash: Color(0x248E3A23),
  );

  static const IqraPageTone night = IqraPageTone(
    name: 'night',
    page: IqraPageColors.nightPage,
    ink: IqraPageColors.nightInk,
    rule: IqraPageColors.nightRule,
    marker: IqraPageColors.nightMarker,
    playingWash: Color(0x12F0A184),
    selectionWash: Color(0x24F0A184),
  );

  static IqraPageTone byName(String name) {
    switch (name) {
      case 'sand':
        return sand;
      case 'night':
        return night;
      default:
        return paper;
    }
  }

  @override
  IqraPageTone copyWith({
    String? name,
    Color? page,
    Color? ink,
    Color? rule,
    Color? marker,
    Color? playingWash,
    Color? selectionWash,
  }) {
    return IqraPageTone(
      name: name ?? this.name,
      page: page ?? this.page,
      ink: ink ?? this.ink,
      rule: rule ?? this.rule,
      marker: marker ?? this.marker,
      playingWash: playingWash ?? this.playingWash,
      selectionWash: selectionWash ?? this.selectionWash,
    );
  }

  @override
  IqraPageTone lerp(covariant ThemeExtension<IqraPageTone>? other, double t) {
    if (other is! IqraPageTone) return this;
    return IqraPageTone(
      name: t < 0.5 ? name : other.name,
      page: Color.lerp(page, other.page, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      marker: Color.lerp(marker, other.marker, t)!,
      playingWash: Color.lerp(playingWash, other.playingWash, t)!,
      selectionWash: Color.lerp(selectionWash, other.selectionWash, t)!,
    );
  }
}

/// Ergonomic accessors: `context.midad`, `context.pageTone`.
extension IqraThemeX on BuildContext {
  IqraPalette get midad => Theme.of(this).extension<IqraPalette>() ?? IqraPalette.light;
  IqraPageTone get pageTone =>
      Theme.of(this).extension<IqraPageTone>() ?? IqraPageTone.paper;
}
