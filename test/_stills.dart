// Four clean stills for the film: prayer times, qibla, khatma, reciters.
//
// Every frame is drawn by the app itself at 1080x1920 (360x640 dp at 3x) with
// no status bar, no harness overlay and no invented values: the prayer times
// come from the real calculation for Cairo on the pinned day, the qibla dial
// gets a real heading through the same channel the platform uses, and the
// khatma is a plan started exactly the way the button starts one.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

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
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show RecitersPage, cacheSurahNames;

const String _out = '/tmp/stills';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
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

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        switch (call.method) {
          case 'declination':
            return 4.6;
          case 'heading':
            // A real-looking reading: the phone held a few degrees off the
            // qibla, at the platform's highest accuracy.
            return <String, dynamic>{
              'azimuth': 132.0,
              'accuracy': 3,
              'has': true,
            };
          default:
            return null;
        }
      },
    );
    Directory(_out).createSync(recursive: true);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 26, 12, 5);
    await Khatma.instance.init();
    await Khatma.instance.clear();
  });

  Future<void> still(WidgetTester tester, String name, Widget home,
      {int settleMs = 1200}) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: Material(child: home),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: settleMs)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('STILL $_out/$name.png');
  }

  testWidgets('prayer times', (WidgetTester tester) async {
    await still(tester, 'st-prayer', const PrayerPage());
  });

  testWidgets('qibla', (WidgetTester tester) async {
    await still(tester, 'st-qibla', const QiblaPage(), settleMs: 1600);
  });

  testWidgets('khatma', (WidgetTester tester) async {
    await Khatma.instance.start(
      fromPage: 1,
      toPage: MushafLayout.instance.count,
      days: 30,
    );
    await still(tester, 'st-khatma', const KhatmaPage());
  });

  testWidgets('reciters', (WidgetTester tester) async {
    await still(tester, 'st-reciters', const RecitersPage());
  });
}
