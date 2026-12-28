// IQRA / Midad design language - colour scheme mapping.
//
// The token file (src/tokens.dart) is generated from tokens/tokens.json.
// This file maps those raw colours onto Material's ColorScheme so that
// Material widgets inherit the identity without any per-widget styling.
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Builds the light ColorScheme from the audited token set.
ColorScheme iqraLightScheme() => ColorScheme(
      brightness: Brightness.light,
      primary: IqraLightColors.primary,
      onPrimary: IqraLightColors.onPrimary,
      primaryContainer: IqraLightColors.primaryContainer,
      onPrimaryContainer: IqraLightColors.onPrimaryContainer,
      secondary: IqraLightColors.accent,
      onSecondary: IqraLightColors.onAccent,
      secondaryContainer: IqraLightColors.accentContainer,
      onSecondaryContainer: IqraLightColors.onAccentContainer,
      tertiary: IqraLightColors.nile,
      onTertiary: Colors.white,
      error: IqraLightColors.error,
      onError: Colors.white,
      errorContainer: IqraLightColors.errorContainer,
      onErrorContainer: IqraLightColors.onErrorContainer,
      surface: IqraLightColors.surface,
      onSurface: IqraLightColors.ink,
      surfaceContainerLowest: IqraLightColors.bg,
      surfaceContainerLow: IqraLightColors.bgElevated,
      surfaceContainer: IqraLightColors.surface,
      surfaceContainerHigh: IqraLightColors.surfaceRaised,
      surfaceContainerHighest: IqraLightColors.surfaceSunken,
      onSurfaceVariant: IqraLightColors.inkSecondary,
      outline: IqraLightColors.borderControl,
      outlineVariant: IqraLightColors.hairline,
      shadow: const Color(0xFF14172B),
      scrim: const Color(0xFF0A0C14),
      inverseSurface: IqraLightColors.surfaceInverse,
      onInverseSurface: IqraLightColors.inkInverse,
      inversePrimary: IqraDarkColors.primary,
      surfaceTint: Colors.transparent,
    );

/// Builds the dark ColorScheme from the audited token set.
ColorScheme iqraDarkScheme() => ColorScheme(
      brightness: Brightness.dark,
      primary: IqraDarkColors.primary,
      onPrimary: IqraDarkColors.onPrimary,
      primaryContainer: IqraDarkColors.primaryContainer,
      onPrimaryContainer: IqraDarkColors.onPrimaryContainer,
      secondary: IqraDarkColors.accent,
      onSecondary: IqraDarkColors.onAccent,
      secondaryContainer: IqraDarkColors.accentContainer,
      onSecondaryContainer: IqraDarkColors.onAccentContainer,
      tertiary: IqraDarkColors.nile,
      onTertiary: const Color(0xFF04191E),
      error: IqraDarkColors.error,
      onError: const Color(0xFF3A0B08),
      errorContainer: IqraDarkColors.errorContainer,
      onErrorContainer: IqraDarkColors.onErrorContainer,
      surface: IqraDarkColors.surface,
      onSurface: IqraDarkColors.ink,
      surfaceContainerLowest: IqraDarkColors.bg,
      surfaceContainerLow: IqraDarkColors.bgElevated,
      surfaceContainer: IqraDarkColors.surface,
      surfaceContainerHigh: IqraDarkColors.surfaceRaised,
      surfaceContainerHighest: IqraDarkColors.surfaceSunken,
      onSurfaceVariant: IqraDarkColors.inkSecondary,
      outline: IqraDarkColors.borderControl,
      outlineVariant: IqraDarkColors.hairline,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF000000),
      inverseSurface: IqraDarkColors.surfaceInverse,
      onInverseSurface: IqraDarkColors.inkInverse,
      inversePrimary: IqraLightColors.primary,
      surfaceTint: Colors.transparent,
    );
