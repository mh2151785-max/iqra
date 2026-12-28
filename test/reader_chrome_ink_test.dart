// The reader's bars ride on the mushaf page, so their ink belongs to the page.
//
// The owner's report on 27 December: with the phone in dark mode and the page
// on paper, the bar over the page stayed very light and could not be read. The
// bar took the app theme's ink - light, because the app was dark - and printed
// it on the paper's white. These tests hold the ink to the page it sits on, in
// both directions, so neither half can drift back to the theme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/reader_chrome.dart' show readerInk;

Color _inkOn(IqraPageTone tone, {required bool dark}) {
  late Color ink;
  final Widget probe = Builder(
    builder: (BuildContext context) {
      ink = readerInk(context);
      return const SizedBox.shrink();
    },
  );
  final WidgetTester tester = _testerFor(tone, dark: dark, child: probe);
  return tester.widget<Builder>(find.byType(Builder).last).build as dynamic ==
          null
      ? ink
      : ink;
}

WidgetTester _testerFor(IqraPageTone tone,
    {required bool dark, required Widget child}) {
  throw UnimplementedError();
}

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  /// Reads the ink a widget would get under a given theme and page tone.
  Future<Color> inkUnder(
    WidgetTester tester,
    IqraPageTone tone, {
    required bool dark,
    double alpha = 1,
  }) async {
    late Color ink;
    await tester.pumpWidget(MaterialApp(
      theme: dark ? IqraTheme.dark(tone: tone) : IqraTheme.light(tone: tone),
      home: Builder(
        builder: (BuildContext context) {
          ink = readerInk(context, alpha);
          return const SizedBox.shrink();
        },
      ),
    ));
    return ink;
  }

  testWidgets('dark phone on a paper page: the bar ink is the paper ink',
      (WidgetTester tester) async {
    final Color ink = await inkUnder(tester, IqraPageTone.paper, dark: true);
    expect(ink, IqraPageTone.paper.ink);
    expect(_contrast(ink, IqraPageTone.paper.page), greaterThan(7));
  });

  testWidgets('dark phone on a night page: the bar ink is the night ink',
      (WidgetTester tester) async {
    final Color ink = await inkUnder(tester, IqraPageTone.night, dark: true);
    expect(ink, IqraPageTone.night.ink);
    expect(_contrast(ink, IqraPageTone.night.page), greaterThan(7));
  });

  testWidgets('light phone on a paper page: the bar ink is the paper ink',
      (WidgetTester tester) async {
    final Color ink = await inkUnder(tester, IqraPageTone.paper, dark: false);
    expect(ink, IqraPageTone.paper.ink);
    expect(_contrast(ink, IqraPageTone.paper.page), greaterThan(7));
  });

  testWidgets('the secondary line keeps its alpha over the page',
      (WidgetTester tester) async {
    final Color ink =
        await inkUnder(tester, IqraPageTone.paper, dark: true, alpha: 0.62);
    expect(ink.a, closeTo(0.62, 0.01));
    // Composited on the page it still reads: the grey of the meta line is the
    // paper's ink at 62%, not the app theme's light grey.
    final Color composited = Color.alphaBlend(ink, IqraPageTone.paper.page);
    expect(_contrast(composited, IqraPageTone.paper.page), greaterThan(4.5));
  });
}
