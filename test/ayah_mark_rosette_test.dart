// The verse mark must never cover an ayah medallion.
//
// This is the regression he reported twice - «التظليل بياخد من الارقام» - and
// the reason it came back is that the medallion stopped being a widget
// placeholder and became the mushaf face's own glyph: the painter's rosette
// guard was looking for U+FFFC and finding nothing, and the outer-edge air was
// widening the shape past the neighbour cut it had just made. Both are fixed,
// so this test measures the thing he saw: on the real reader page, reached the
// way the app reaches it, no mark rect touches a medallion.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
  });

  // Pages that have bitten, plus a single-line ayah and a page whose surah
  // begins mid-page.
  for (final int page in <int>[2, 99, 499, 604]) {
    testWidgets('page $page: the mark keeps clear of every medallion',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: ReaderPage(page: page),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 300));

      final List<Ayah> ayahs = MushafLayout.instance.ayahsOfPage(page);
      expect(ayahs, isNotEmpty, reason: 'the reader must lay page $page out');
      final Ayah target = ayahs[ayahs.length ~/ 2];
      ReaderPage.jump?.call(
          page: page, surah: target.surah, ayah: target.ayah);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)));
      await tester.pump(const Duration(milliseconds: 300));

      // The pages either side are measured 350 ms after this one settles, on
      // purpose: that prewarm is what keeps a turn inside a frame. Let it run
      // out so the test ends without a timer still pending.
      for (int i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      final List<CustomPaint> paints = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((CustomPaint p) => p.painter is AyahHighlightPainter)
          .toList();
      expect(paints, isNotEmpty,
          reason: 'page $page lit no mark, so there is nothing to measure');

      var measured = 0;
      for (final CustomPaint p in paints) {
        final AyahHighlightPainter hp = p.painter! as AyahHighlightPainter;
        final Size size = tester.getSize(find.byWidget(p));
        final AyahMarkLayout layout = hp.computeMarkLayout(size);

        // When the painter carries the paragraph's own boxes, the medallions
        // come from that same paragraph and the two are compared in one space.
        final List<Rect>? sameSpace = hp.liveRosettes;
        if (sameSpace != null) {
          for (final Rect mark in layout.rects) {
            for (final Rect rosette in sameSpace) {
              expect(mark.overlaps(rosette), isFalse,
                  reason: 'the mark must not cover the ayah number');
            }
          }
          measured++;
          continue;
        }

        final TextPainter tp = TextPainter(
          text: TextSpan(children: hp.spans, style: hp.style),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          strutStyle: mushafStrut(hp.style),
          textHeightBehavior: const TextHeightBehavior(),
        )..setPlaceholderDimensions(hp.placeholders);
        tp.layout(maxWidth: size.width);
        final String text = tp.text!.toPlainText();

        final List<Rect> medallions = <Rect>[];
        for (final int at in hp.rosettes) {
          var end = at;
          while (end < text.length &&
              text.codeUnitAt(end) >= 0x0660 &&
              text.codeUnitAt(end) <= 0x0669) {
            end++;
          }
          if (end == at) continue;
          Rect? box;
          for (final TextBox b in tp.getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: end),
            boxHeightStyle: ui.BoxHeightStyle.tight,
          )) {
            final Rect r = Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
            box = box == null ? r : box.expandToInclude(r);
          }
          if (box != null) medallions.add(box);
        }
        expect(medallions, isNotEmpty,
            reason: 'the run on page $page reports no medallion');
        measured += medallions.length;

        for (final Rect rect in layout.rects) {
          for (final Rect m in medallions) {
            final double overlapX = rect.right - m.left > 0 && m.right - rect.left > 0
                ? (rect.right < m.right ? rect.right : m.right) -
                    (rect.left > m.left ? rect.left : m.left)
                : 0;
            final double overlapY = rect.bottom - m.top > 0 && m.bottom - rect.top > 0
                ? (rect.bottom < m.bottom ? rect.bottom : m.bottom) -
                    (rect.top > m.top ? rect.top : m.top)
                : 0;
            // A share of the medallion's height means the same line; a
            // different line is the band clamp's business and is not a cover.
            final bool sameLine = overlapY > m.height * 0.4;
            expect(sameLine && overlapX > 0.01, isFalse,
                reason: 'page $page ${target.surah}:${target.ayah}: the mark '
                    'covers a medallion - rect '
                    '[${rect.left.toStringAsFixed(1)},'
                    '${rect.right.toStringAsFixed(1)}] vs medallion '
                    '[${m.left.toStringAsFixed(1)},${m.right.toStringAsFixed(1)}]');
          }
        }
      }
      expect(measured, greaterThan(0));
    });
  }
}
