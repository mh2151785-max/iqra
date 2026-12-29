// IQRA / Midad theme entry point.
//
//   MaterialApp(
//     theme: IqraTheme.light(),
//     darkTheme: IqraTheme.dark(),
//     themeMode: ThemeMode.system,
//     builder: (context, child) => Directionality(
//       textDirection: TextDirection.rtl,
//       child: child ?? const SizedBox.shrink(),
//     ),
//     home: const HomeDashboard(),
//   )
//
// Arabic only in v1: the app sets TextDirection.rtl once, in main(), so no
// screen has to think about direction. Every text style here is left/right
// agnostic; alignment is decided by the layout.
import 'package:flutter/material.dart';

import 'color_scheme.dart';
import 'component_themes.dart';
import 'extensions.dart';
import 'tokens.dart';
import 'typography.dart';

/// Page transition used for every route: a 280 ms fade with an 8 dp rise.
/// Calm, no zoom, no shared-axis; the tab bar stays put underneath.
class IqraPageTransitionsBuilder extends PageTransitionsBuilder {
  const IqraPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) return child;
    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: IqraEasing.standard,
      reverseCurve: IqraEasing.accelerate,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class IqraTheme {
  IqraTheme._();

  /// Light theme. [tone] is the mushaf page tone the reader has chosen; it is
  /// carried on the theme so the reader and the page-preview thumbnails on the
  /// home dashboard always agree.
  static ThemeData light({IqraPageTone tone = IqraPageTone.paper}) {
    final ColorScheme scheme = iqraLightScheme();
    return _build(scheme, IqraPalette.light, tone);
  }

  /// Dark theme. The mushaf tone is independent: pass the reader's choice.
  static ThemeData dark({IqraPageTone tone = IqraPageTone.night}) {
    final ColorScheme scheme = iqraDarkScheme();
    return _build(scheme, IqraPalette.dark, tone);
  }

  static ThemeData _build(ColorScheme scheme, IqraPalette palette, IqraPageTone tone) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: iqraTextTheme(),
      primaryTextTheme: iqraTextTheme(),
      scaffoldBackgroundColor:
          scheme.brightness == Brightness.light ? IqraLightColors.bg : IqraDarkColors.bg,
      canvasColor: scheme.surface,
      dividerColor: palette.hairline,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: IqraPageTransitionsBuilder(),
          TargetPlatform.iOS: IqraPageTransitionsBuilder(),
        },
      ),
      appBarTheme: IqraComponentThemes.appBar(scheme, palette),
      filledButtonTheme: IqraComponentThemes.filledButton(scheme),
      outlinedButtonTheme: IqraComponentThemes.outlinedButton(scheme, palette),
      textButtonTheme: IqraComponentThemes.textButton(scheme),
      iconButtonTheme: IqraComponentThemes.iconButton(scheme, palette),
      inputDecorationTheme: IqraComponentThemes.input(scheme, palette),
      switchTheme: IqraComponentThemes.switchTheme(scheme, palette),
      chipTheme: IqraComponentThemes.chip(scheme, palette),
      dividerTheme: IqraComponentThemes.divider(palette),
      bottomSheetTheme: IqraComponentThemes.bottomSheet(scheme, palette),
      snackBarTheme: IqraComponentThemes.snackBar(scheme, palette),
      popupMenuTheme: IqraComponentThemes.popupMenu(scheme, palette),
      progressIndicatorTheme: IqraComponentThemes.progress(scheme, palette),
      sliderTheme: IqraComponentThemes.slider(scheme, palette),
      listTileTheme: IqraComponentThemes.listTile(palette),
      tooltipTheme: IqraComponentThemes.tooltip(scheme, palette),
      extensions: <ThemeExtension<dynamic>>[palette, tone],
    );
  }
}
