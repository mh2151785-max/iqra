/// IQRA / Midad design language for Flutter.
///
/// Two things live here:
///   1. the theme (`IqraTheme.light()` / `IqraTheme.dark()`), which every screen
///      inherits, and
///   2. the tokens (`IqraSpace`, `IqraRadius`, `IqraType`, `IqraMushafText`,
///      `IqraDuration`, `IqraEasing`), which every custom component uses so that
///      spacing and motion never drift from the design system.
library iqra_theme;

export 'src/color_scheme.dart' show iqraLightScheme, iqraDarkScheme;
export 'src/component_themes.dart' show IqraComponentThemes;
export 'src/extensions.dart'
    show IqraPalette, IqraPageTone, IqraThemeX;
export 'src/theme.dart' show IqraTheme, IqraPageTransitionsBuilder;
export 'src/tokens.dart';
export 'src/typography.dart' show iqraTextTheme, IqraMushafText, IqraReading;
