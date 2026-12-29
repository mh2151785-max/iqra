// Does the reader paint its own background, or does it show whatever is
// behind it? A frame captured over a magenta route answers that in one count:
// zero magenta pixels means the page card and the reader's scaffold are
// opaque, and any magenta means the app is relying on its parent for its
// ground - which would show the first time the reader is composited over
// anything.
import 'dart:io';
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
import 'package:iqra/ui/quran_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

const Color magenta = Color(0xFFFF00FF);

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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  Future<int> magentaPixels(WidgetTester tester,
      {required bool night, required String frameName}) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    Settings.instance.pageTone = night ? 'night' : 'paper';
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: night ? IqraTheme.dark() : IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        // The ground the reader is composited over. Nothing about it is the
        // app's own colour, so anything that shows through is transparent.
        home: const ColoredBox(color: magenta),
      ),
    ));
    await tester.pump();
    final NavigatorState nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(
        builder: (BuildContext c) => const ReaderPage(page: 42)));
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final RenderRepaintBoundary b =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ByteData bd;
    await tester.runAsync(() async {
      final ui.Image img = await b.toImage(pixelRatio: 2);
      bd = (await img.toByteData(format: ui.ImageByteFormat.png))!;
      File('/downloads/$frameName.png').writeAsBytesSync(bd.buffer.asUint8List());
    });
    // Count in-process from the same pixels, so the number and the frame are
    // the same image.
    final ui.Image img2 = await tester.runAsync(() async {
      final ui.Image im = await b.toImage(pixelRatio: 2);
      return im;
    }) as ui.Image;
    final ByteData? raw = await tester.runAsync<ByteData?>(
        () => img2.toByteData(format: ui.ImageByteFormat.rawRgba));
    final Uint8List px = raw!.buffer.asUint8List();
    int count = 0;
    for (int i = 0; i + 3 < px.length; i += 4) {
      if ((px[i] - magenta.r * 255).abs() < 6 &&
          (px[i + 1] - magenta.g * 255).abs() < 6 &&
          (px[i + 2] - magenta.b * 255).abs() < 6) {
        count++;
      }
    }
    return count;
  }

  testWidgets('the reader paints its own ground on paper',
      (WidgetTester tester) async {
    final int n = await magentaPixels(tester,
        night: false, frameName: '_opaque-paper');
    // ignore: avoid_print
    print('MAGENTA paper=$n');
    expect(n, 0, reason: 'the reader showed the route behind it');
  });

  testWidgets('the reader paints its own ground at night',
      (WidgetTester tester) async {
    final int n =
        await magentaPixels(tester, night: true, frameName: '_opaque-night');
    // ignore: avoid_print
    print('MAGENTA night=$n');
    expect(n, 0, reason: 'the reader showed the route behind it');
  });
}
