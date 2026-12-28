# iqra_theme — Midad design language for Flutter

The theme package for IQRA. It carries the colour system, the type scale, the
spacing/radius/motion tokens and every Material component theme the five tabs
need. Nothing in it is a screen; screens are specified in `../docs/04-screens.md`.

## Use it

```yaml
dependencies:
  flutter:
    sdk: flutter
  iqra_theme:
    path: packages/iqra_theme
```

```dart
MaterialApp(
  theme: IqraTheme.light(tone: IqraPageTone.paper),
  darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
  themeMode: ThemeMode.system,
  builder: (context, child) => Directionality(
    textDirection: TextDirection.rtl,
    child: child ?? const SizedBox.shrink(),
  ),
  home: const HomeDashboard(),
);
```

`IqraTheme.light/dark` take the mushaf page tone (`paper`, `sand`, `night`)
because the reading surface is a user preference, independent of the app theme.
Store the chosen tone name (`IqraPageTone.name`) in settings and pass it in.

## What is inside

| File | Holds |
| --- | --- |
| `lib/src/tokens.dart` | generated from `../tokens/tokens.json` — colours, type steps, space, radii, durations, easings |
| `lib/src/color_scheme.dart` | `ColorScheme` for light and dark, built from the audited tokens |
| `lib/src/typography.dart` | the interface `TextTheme`, `IqraMushafText` (five mushaf sizes), `IqraReading` (long-form measure) |
| `lib/src/extensions.dart` | `IqraPalette` (three ink ranks, hairlines, prayer states, hero surface) and `IqraPageTone`, both as `ThemeExtension`s |
| `lib/src/component_themes.dart` | buttons, input, switch, chip, divider, sheet, snack bar, progress, slider, list tile, tooltip, app bar |
| `lib/src/theme.dart` | `ThemeData` assembly and the 280 ms page transition |

## Rules the theme already enforces

- **No letter-spacing on Arabic** except the 11 sp tab label (0.2 logical px).
- **Line heights are multipliers**, never fixed pixels, so harakat keep their
  clearance at every size.
- **One weight for the mushaf.** Amiri Quran ships a single weight; faux bold
  smears the marks, so `IqraMushafText` never goes above `w400`.
- **Text colours are explicit.** Styles are built with `color: null` and screens
  colour them from `IqraPalette`, so a style can never inherit a stray colour.
- **Reduced motion is respected** in the page transition
  (`MediaQuery.disableAnimations`).

## Fonts and licences

Both families are bundled in `fonts/` with their licence files and are
registered in `pubspec.yaml`:

| Family | Use | Licence | File |
| --- | --- | --- | --- |
| Amiri Quran | mushaf text | SIL Open Font License 1.1 | `fonts/OFL-AmiriQuran.txt` |
| IBM Plex Sans Arabic | interface | SIL Open Font License 1.1 | `fonts/OFL-IBMPlexSansArabic.txt` |

OFL allows bundling and redistribution inside an application. Ship both licence
files in the app's licence screen (More → Sources and licences) and keep the
reserved font names unchanged.

## Verified

- Colour pairings: 73/73 declared pairings pass WCAG 2.1 at their stated
  thresholds — see `../tokens/contrast.md`. Regenerate with
  `python3 ../tokens/gen_tokens.py`.
- The theme was **not compiled** in the environment where it was written (no
  Flutter/Dart toolchain was installed there). It targets Flutter 3.27+ /
  Material 3 and uses `WidgetStateProperty` (not the removed
  `MaterialStateProperty`). Run `flutter analyze` on first inclusion and treat
  any error as a design-system bug, not a screen bug.
