// The ⇅ mark on a page that scrolls.
//
// A page whose content is taller than its frame at the chosen size scrolls
// inside that frame, and the reader marks it beside the page number. Both
// failure directions are quiet: a mark on a page that fits teaches the reader
// to ignore it, and no mark on a page that scrolls leaves a cut page with no
// explanation.
//
// Measured inside the shell, because that is the box the reader really gets.
// The frame measures its page after layout and the mark is drawn on the frame
// after that, so the helper pumps until the reader has settled rather than
// trusting one frame - which is exactly how this was first reported as a defect
// when it was only under-pumped.
//
// The expectation is measured too, not listed. This test used to carry a list
// of pages it believed scroll at the second size; measured, the densest of them
// needs 792 dp in a 796 dp box and fits, because a page may give up to 8% of its
// leading before it scrolls. A stored list is a measurement of the day it was
// written. So the harness reads the page's real height out of the render tree -
// the sum of the page Column's children is what the page needs, the Column's own
// box is what it got - and the mark has to agree with the difference, in both
// directions: a mark on a page that fits fails, and so does a page that scrolls
// with no mark.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart'
    show cacheSurahNames, openReader, kPageAbsorbDp;
import 'package:iqra/ui/shell.dart';

Future<void> _font(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
        .load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    PrayerService.instance.compute();
  });

  testWidgets('the mark agrees with the page\'s real height, at every size',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final Widget app = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const RootShell(),
    );

    /// The page's real height against the box it was given, read from the
    /// render tree: what the page needs, what it got, and whether the reader
    /// marked it.
    Future<List<double>> look(int page) async {
      // A blank tree between pages: the reader is pushed as a route, and
      // re-pumping the same app instance would keep the route it left behind.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(app);
      await tester.pump(const Duration(milliseconds: 60));
      RootShell.tab.value = 2;
      await tester.pump(const Duration(milliseconds: 80));
      openReader(tester.element(find.byType(RootShell)), page: page);
      // The page lays out, the frame measures it in a post-frame callback, the
      // reader sets state, and the bar draws the mark on the following frame.
      for (int i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
        // The page is drawn once before it is measured, and on the pages the
        // prediction comes out short for that first frame is a squeezed Column,
        // which is a RenderFlex overflow in debug. It is one frame and the
        // frame that follows is the scroll one; anything else thrown in here is
        // a real failure and is not swallowed.
        Object? thrown = tester.takeException();
        while (thrown != null) {
          if (!thrown.toString().startsWith('A RenderFlex overflowed')) {
            fail('unexpected exception on page $page: $thrown');
          }
          thrown = tester.takeException();
        }
      }
      final bool marked = find.byIcon(Icons.swap_vert).evaluate().isNotEmpty;

      final Finder frame = find.byKey(ValueKey<int>(page));
      if (frame.evaluate().isEmpty) {
        return <double>[marked ? 1 : 0, 0, 0];
      }
      // The page's own Column is the tallest one in the frame: everything else
      // in there is a header of a line or two.
      RenderFlex? pageColumn;
      Element? pageColumnElement;
      double tallest = -1;
      for (final Element e
          in find.descendant(of: frame, matching: find.byType(Column)).evaluate()) {
        final RenderFlex f = e.renderObject! as RenderFlex;
        double sum = 0;
        RenderBox? c = f.firstChild;
        while (c != null) {
          sum += c.size.height;
          c = f.childAfter(c);
        }
        if (sum > tallest) {
          tallest = sum;
          pageColumn = f;
          pageColumnElement = e;
        }
      }
      if (pageColumn == null) return <double>[marked ? 1 : 0, 0, 0];
      // A Column squeezed into a box still lays its children out at their own
      // heights, so their sum is what the page needs - which is the number the
      // frame's own decision is made from.
      final double needed = tallest;
      // A page that already scrolls is laid out with no height limit, so the
      // box comes from the frame less the page's own padding - the same box the
      // frame measured the page against.
      double box = pageColumn.constraints.maxHeight;
      if (!box.isFinite) {
        final Finder pad = find
            .ancestor(
              of: find.byElementPredicate(
                  (Element e) => identical(e, pageColumnElement)),
              matching: find.byType(Padding),
            )
            .first;
        final EdgeInsets insets =
            tester.widget<Padding>(pad).padding as EdgeInsets;
        // The scrolling page sits in a scroll view that has headroom of its
        // own; the frame measured the page against the viewport less both
        // paddings, so the same box is rebuilt here.
        final Finder scrollFinder = find
            .descendant(of: frame, matching: find.byType(SingleChildScrollView))
            .first;
        final SingleChildScrollView scrollView =
            tester.widget<SingleChildScrollView>(scrollFinder);
        final EdgeInsets scrollPad =
            scrollView.padding as EdgeInsets? ?? EdgeInsets.zero;
        box = tester.getSize(scrollFinder).height -
            scrollPad.vertical -
            insets.vertical;
      }
      return <double>[marked ? 1 : 0, needed, box];
    }

    // A spread of pages, short and dense, at the size the reader opens on and
    // at the largest one.
    const List<int> pages = <int>[1, 42, 77, 100, 552, 565, 576, 604];
    int scrolls = 0;
    for (final int step in <int>[2, 4]) {
      Settings.instance.mushafStep = step;
      for (final int p in pages) {
        final List<double> seen = await look(p);
        final bool marked = seen[0] == 1;
        final double needed = seen[1];
        final double box = seen[2];
        // The same rule the frame applies: a page over by the absorbed pixels
        // only is not a page that scrolls.
        final bool shouldMark = needed - box > kPageAbsorbDp;
        if (shouldMark) scrolls++;
        // ignore: avoid_print
        print('MARK step=$step page=$p needed=${needed.toStringAsFixed(1)} '
            'box=${box.toStringAsFixed(1)} marked=$marked '
            'should=$shouldMark');
        expect(marked, shouldMark,
            reason: 'page $p at step $step needs '
                '${needed.toStringAsFixed(1)} dp in a '
                '${box.toStringAsFixed(1)} dp box, so the mark must be '
                '${shouldMark ? "there" : "absent"}');
      }
    }
    // The test proves nothing about the mark if every page it looked at fits:
    // the second direction has to be exercised too.
    expect(scrolls, greaterThan(0),
        reason: 'at least one page must really scroll, or the positive case '
            'is not covered');
  });
}
