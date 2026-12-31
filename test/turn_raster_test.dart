// The turn's picture, proven rather than asserted.
//
// While a page turns, the text on it does not change: the same page moves. So
// the frame can be drawn from a picture of the page taken at its exact pixel
// size instead of painting Uthmani text again on every frame of the gesture.
//
// The picture ships only if it is the page. This renders the same mid-turn
// frame twice - once drawn from the picture, once drawn live - and diffs them
// pixel by pixel. Anything but a handful of differing pixels means the picture
// is not the page, and the picture does not ship.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

Future<void> _font(String family, List<String> assets) async {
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
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.instance.compute();
  });

  Future<void> settle(WidgetTester tester, [int ms = 300]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 60));
  }

  /// Renders the reader on [page], drags a quarter of the way through a turn
  /// and hands back the frame.
  Future<ByteData> midTurn(WidgetTester tester, int page) async {
    final GlobalKey key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? w) => RepaintBoundary(
        key: key,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: ReaderPage(page: page),
    ));
    for (int i = 0; i < 30 && !MushafLayout.instance.ready; i++) {
      await settle(tester);
    }
    await settle(tester, 900);
    // The picture is taken after a painted frame and arrives asynchronously.
    for (int i = 0; i < 6; i++) {
      await settle(tester, 200);
    }

    final TestGesture g = await tester.startGesture(const Offset(195, 420));
    await g.moveBy(const Offset(-90, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));

    final ByteData data = (await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // At the device's own ratio: the picture is taken at 2x and drawn back
      // at 2x, so a frame grabbed at 1x would compare two different samplings
      // of the same page and report antialiasing as a difference.
      final ui.Image img = await b.toImage(pixelRatio: 2);
      final ByteData? d =
          await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      return d!;
    }))!;
    await g.up();
    await settle(tester, 200);
    return data;
  }

  testWidgets('the picture and the live page are the same frame',
      (WidgetTester tester) async {
    iqraTurnRaster = true;
    iqraRasterFrames = 0;
    final ByteData fromPicture = await midTurn(tester, 300);
    File('/tmp/raster-picture.rgba').writeAsBytesSync(fromPicture.buffer.asUint8List());
    expect(iqraRasterFrames, greaterThan(0),
        reason: 'the picture path actually drew the mid-turn frame');

    iqraTurnRaster = false;
    final ByteData live = await midTurn(tester, 300);
    File('/tmp/raster-live.rgba').writeAsBytesSync(live.buffer.asUint8List());
    iqraTurnRaster = true;

    expect(live.lengthInBytes, fromPicture.lengthInBytes,
        reason: 'the two frames are the same size');
    final Uint8List a = fromPicture.buffer.asUint8List();
    final Uint8List b = live.buffer.asUint8List();
    int differing = 0;
    int worst = 0;
    for (int i = 0; i + 3 < a.length; i += 4) {
      final int dr = (a[i] - b[i]).abs();
      final int dg = (a[i + 1] - b[i + 1]).abs();
      final int dbb = (a[i + 2] - b[i + 2]).abs();
      final int d = dr > dg ? (dr > dbb ? dr : dbb) : (dg > dbb ? dg : dbb);
      if (d > 8) differing++;
      if (d > worst) worst = d;
    }
    final int pixels = a.length ~/ 4;
    // Where the differences are, so a wrong picture can be looked at.
    int width = 780;
    int minX = 1 << 30, minY = 1 << 30, maxX = -1, maxY = -1;
    for (int i = 0; i + 3 < a.length; i += 4) {
      final int d = (a[i] - b[i]).abs() +
          (a[i + 1] - b[i + 1]).abs() +
          (a[i + 2] - b[i + 2]).abs();
      if (d <= 12) continue;
      final int px = (i ~/ 4) % width;
      final int py = (i ~/ 4) ~/ width;
      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
    }
    // ignore: avoid_print
    print('RASTERBOX x=$minX..$maxX y=$minY..$maxY');
    final double share = differing / pixels;
    // ignore: avoid_print
    print('RASTERDIFF differing=$differing of $pixels '
        '(${(share * 100).toStringAsFixed(3)}%) worst=$worst');
    expect(share, lessThan(0.005),
        reason: 'the picture must be the page: $differing of $pixels pixels '
            'differ, worst channel delta $worst');
  });
}
