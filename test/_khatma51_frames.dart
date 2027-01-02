// The khatma screen after the five fixes: light Arabic, dark Arabic, English.
import 'dart:convert';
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
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

Future<void> _ff(String fam, String path) async {
  final Uint8List b = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(fam)
    ..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs', <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _ff('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    await Content.instance.init();
    await MushafLayout.instance.load();
  });

  Future<void> shot(WidgetTester tester, String name, String lang,
      Brightness brightness, int planDays) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'khatma': jsonEncode(<String, dynamic>{
        'plan': <String, dynamic>{
          'from': 1,
          'to': 604,
          'days': planDays,
          'start': '2026-12-27T00:00:00.000',
          'completed': null,
        },
        'days': <dynamic>[
          <String, dynamic>{
            'date': '2026-12-27',
            'pages': List<int>.generate(21, (int i) => i + 1),
            'manual': 0,
          },
          // A day with a gap: 22 to 25 and then 30 to 33. Twelve pages, but
          // not a run - the log must say the count and no range.
          <String, dynamic>{
            'date': '2026-12-28',
            'pages': <int>[22, 23, 24, 25, 30, 31, 32, 33],
            'manual': 4,
          },
          // A clean run: 34 to 45.
          <String, dynamic>{
            'date': '2026-12-29',
            'pages': List<int>.generate(12, (int i) => i + 34),
            'manual': 0,
          },
        ],
      }),
    });
    await Settings.instance.init();
    Settings.instance.language = lang;
    PrayerService.clock = () => DateTime(2026, 12, 30, 9);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 30, 9));
    PrayerService.instance.compute();
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 30, 9);
    await k.init();

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.dark
          ? IqraTheme.dark(tone: IqraPageTone.paper)
          : IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: RepaintBoundary(key: key, child: const KhatmaPage()),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('SHOT $name  today=${k.todayRequired} remaining=${k.todayRemaining} next=${k.nextPage}');
  }

  testWidgets('khatma ar light 30', (WidgetTester tester) async {
    await shot(tester, 'k51-1-plan-ar-30', 'ar', Brightness.light, 30);
  });
  testWidgets('khatma ar light 60', (WidgetTester tester) async {
    await shot(tester, 'k51-2-plan-ar-60', 'ar', Brightness.light, 60);
  });
  testWidgets('khatma ar light 90', (WidgetTester tester) async {
    await shot(tester, 'k51-3-plan-ar-90', 'ar', Brightness.light, 90);
  });
  testWidgets('khatma ar light 180', (WidgetTester tester) async {
    await shot(tester, 'k51-4-plan-ar-180', 'ar', Brightness.light, 180);
  });
  testWidgets('khatma ar dark', (WidgetTester tester) async {
    await shot(tester, 'k51-5-plan-ar-dark', 'ar', Brightness.dark, 180);
  });
  testWidgets('khatma en light', (WidgetTester tester) async {
    await shot(tester, 'k51-6-plan-en-light', 'en', Brightness.light, 180);
  });
}
