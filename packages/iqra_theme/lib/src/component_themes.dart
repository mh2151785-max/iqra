// IQRA / Midad component themes.
//
// Every Material component the five tabs use is themed here once, so screens
// never restyle a button by hand. Components that the design language gives a
// bespoke shape to (the prayer hero, the tab bar, the mushaf page, the dhikr
// card) are built as widgets in the app, not as Material overrides - see
// docs/02-components.md for which is which.
import 'package:flutter/material.dart';

import 'extensions.dart';
import 'tokens.dart';

class IqraComponentThemes {
  IqraComponentThemes._();

  static AppBarTheme appBar(ColorScheme scheme, IqraPalette palette) {
    return AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: IqraSpace.s4,
      toolbarHeight: 56,
      iconTheme: IconThemeData(color: palette.inkSecondary, size: 23),
      actionsIconTheme: IconThemeData(color: palette.inkSecondary, size: 23),
      titleTextStyle: IqraType.h3.style(color: palette.ink, family: IqraFonts.ui),
    );
  }

  static FilledButtonThemeData filledButton(ColorScheme scheme) {
    return FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(Size(64, 48)),
        padding: const WidgetStatePropertyAll<EdgeInsets>(
          EdgeInsets.symmetric(horizontal: IqraSpace.s5, vertical: IqraSpace.s4),
        ),
        // The app's boxy control radius, not a stadium. A stadium on a 48 dp
        // button is a radius of 24, which reads as a lozenge - he called it a
        // blob at 4x on the home screen's متابعة button. Every other control
        // in the app sits at IqraRadius.rSm and so does this now.
        shape: const WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(IqraRadius.rSm)),
          ),
        ),
        textStyle: WidgetStatePropertyAll<TextStyle>(
          IqraType.label.style(family: IqraFonts.ui),
        ),
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return scheme.onSurface.withAlpha(31);
          // Pressed must resolve from the active scheme: the light navy on a
          // dark screen is a near-invisible flash, and the onPrimary foreground
          // stays dark, so the label would go near-black on navy mid-press.
          if (states.contains(WidgetState.pressed)) {
            return scheme.brightness == Brightness.light
                ? IqraLightColors.primaryPressed
                : IqraDarkColors.primaryPressed;
          }
          return scheme.primary;
        }),
        foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return scheme.onSurface.withAlpha(97);
          return scheme.onPrimary;
        }),
        elevation: const WidgetStatePropertyAll<double>(0),
        overlayColor: const WidgetStatePropertyAll<Color>(Color(0x14FFFFFF)),
      ),
    );
  }

  static OutlinedButtonThemeData outlinedButton(ColorScheme scheme, IqraPalette palette) {
    return OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(Size(64, 48)),
        padding: const WidgetStatePropertyAll<EdgeInsets>(
          EdgeInsets.symmetric(horizontal: IqraSpace.s5, vertical: IqraSpace.s4),
        ),
        // One shape family. A stadium on a 48 dp control is a radius of 24,
        // which is a lozenge, and he asked for one boxy language across the
        // whole app: rSm here, the same corner every filled button, pill and
        // card already uses.
        shape: const WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(IqraRadius.rSm)),
          ),
        ),
        textStyle: WidgetStatePropertyAll<TextStyle>(
          IqraType.label.style(family: IqraFonts.ui),
        ),
        side: WidgetStateProperty.resolveWith<BorderSide>((states) {
          final Color color = states.contains(WidgetState.pressed)
              ? palette.borderControlStrong
              : palette.borderControl;
          return BorderSide(color: color, width: 1);
        }),
        foregroundColor: WidgetStatePropertyAll<Color>(scheme.primary),
        backgroundColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      ),
    );
  }

  static TextButtonThemeData textButton(ColorScheme scheme) {
    return TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 44)),
        padding: const WidgetStatePropertyAll<EdgeInsets>(
          EdgeInsets.symmetric(horizontal: IqraSpace.s3, vertical: IqraSpace.s3),
        ),
        // Boxy like the rest, and it keeps its own 44 dp minimum: a text
        // action inline in a sentence must not grow to a button's 48.
        shape: const WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(IqraRadius.rSm)),
          ),
        ),
        textStyle: WidgetStatePropertyAll<TextStyle>(
          IqraType.label.style(family: IqraFonts.ui),
        ),
        foregroundColor: WidgetStatePropertyAll<Color>(scheme.primary),
        overlayColor: const WidgetStatePropertyAll<Color>(Color(0x142E3478)),
      ),
    );
  }

  /// Icon buttons had no theme at all, so every one of them took Flutter's
  /// default shape and ink. They are controls like any other: one corner, one
  /// minimum size, and a splash that matches the row it sits in.
  static IconButtonThemeData iconButton(ColorScheme scheme, IqraPalette palette) {
    return IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
        shape: const WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(IqraRadius.rSm)),
          ),
        ),
        iconSize: const WidgetStatePropertyAll<double>(24),
        foregroundColor: WidgetStatePropertyAll<Color>(palette.ink),
        overlayColor: const WidgetStatePropertyAll<Color>(Color(0x142E3478)),
      ),
    );
  }

  static InputDecorationTheme input(ColorScheme scheme, IqraPalette palette) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(IqraRadius.rSm),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceSunken,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: IqraSpace.s4,
        vertical: IqraSpace.s4,
      ),
      hintStyle: IqraType.body.style(color: palette.inkTertiary, family: IqraFonts.ui),
      labelStyle: IqraType.label.style(color: palette.inkSecondary, family: IqraFonts.ui),
      border: border(palette.hairline, 1),
      enabledBorder: border(palette.hairline, 1),
      focusedBorder: border(scheme.primary, 1.5),
      errorBorder: border(palette.error, 1),
      focusedErrorBorder: border(palette.error, 1.5),
      errorStyle: IqraType.caption.style(color: palette.error, family: IqraFonts.ui),
    );
  }

  static SwitchThemeData switchTheme(ColorScheme scheme, IqraPalette palette) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) return palette.inkDisabled;
        return palette.surface;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) return palette.surfaceSunken;
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return palette.borderControl;
      }),
      trackOutlineColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }

  static ChipThemeData chip(ColorScheme scheme, IqraPalette palette) {
    return ChipThemeData(
      backgroundColor: palette.surface,
      selectedColor: scheme.primaryContainer,
      disabledColor: palette.surfaceSunken,
      side: BorderSide(color: palette.borderControl, width: 1),
      // A chip is a control here, so it takes the same corner as a button.
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(IqraRadius.rSm)),
      ),
      labelStyle: IqraType.label.style(color: palette.inkSecondary, family: IqraFonts.ui),
      secondaryLabelStyle:
          IqraType.label.style(color: scheme.onPrimaryContainer, family: IqraFonts.ui),
      padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s4, vertical: IqraSpace.s2),
      labelPadding: const EdgeInsets.symmetric(horizontal: IqraSpace.s2),
      showCheckmark: false,
    );
  }

  /// Every menu the app opens - the adhan mode behind each prayer row, the
  /// reader's, the settings' - was Material's default: a square white sheet
  /// with a hard edge. The owner's note on 29 December was that the panel that
  /// drops under a prayer row has to look like the shipped one: a rounded card
  /// in the app's own surface, no border, a soft shadow.
  static PopupMenuThemeData popupMenu(ColorScheme scheme, IqraPalette palette) {
    return PopupMenuThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IqraRadius.rMd),
      ),
      textStyle: IqraType.body.style(color: palette.ink, family: IqraFonts.ui),
    );
  }

  static DividerThemeData divider(IqraPalette palette) {
    return DividerThemeData(
      color: palette.hairline,
      thickness: 1,
      space: 1,
    );
  }

  static BottomSheetThemeData bottomSheet(ColorScheme scheme, IqraPalette palette) {
    return BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: scheme.surface,
      modalBarrierColor: palette.scrim,
      showDragHandle: true,
      dragHandleColor: palette.borderControl,
      dragHandleSize: const Size(36, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(IqraRadius.rLg)),
      ),
      constraints: const BoxConstraints(maxWidth: 560),
    );
  }

  static SnackBarThemeData snackBar(ColorScheme scheme, IqraPalette palette) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle:
          IqraType.body.style(color: scheme.onInverseSurface, family: IqraFonts.ui),
      actionTextColor: scheme.inversePrimary,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
      ),
      insetPadding: const EdgeInsets.all(IqraSpace.s5),
    );
  }

  static ProgressIndicatorThemeData progress(ColorScheme scheme, IqraPalette palette) {
    return ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: palette.surfaceSunken,
      circularTrackColor: palette.surfaceSunken,
      linearMinHeight: 4,
      refreshBackgroundColor: palette.surface,
    );
  }

  static SliderThemeData slider(ColorScheme scheme, IqraPalette palette) {
    return SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: palette.surfaceSunken,
      thumbColor: scheme.primary,
      overlayColor: const Color(0x142E3478),
      trackHeight: 4,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      valueIndicatorColor: scheme.inverseSurface,
      valueIndicatorTextStyle:
          IqraType.caption.style(color: scheme.onInverseSurface, family: IqraFonts.ui),
    );
  }

  static ListTileThemeData listTile(IqraPalette palette) {
    return ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: IqraSpace.s5),
      minVerticalPadding: IqraSpace.s3,
      iconColor: palette.inkSecondary,
      textColor: palette.ink,
      titleTextStyle: IqraType.bodyStrong.style(color: palette.ink, family: IqraFonts.ui),
      subtitleTextStyle:
          IqraType.caption.style(color: palette.inkTertiary, family: IqraFonts.ui),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(IqraRadius.rMd)),
    );
  }

  static TooltipThemeData tooltip(ColorScheme scheme, IqraPalette palette) {
    return TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(IqraRadius.rXs),
      ),
      textStyle: IqraType.caption.style(color: scheme.onInverseSurface, family: IqraFonts.ui),
      waitDuration: const Duration(milliseconds: 500),
    );
  }
}
