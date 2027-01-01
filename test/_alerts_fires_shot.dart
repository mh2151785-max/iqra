// The alerts page with a real fire log, to see the line a person reads.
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
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2027, 1, 1, 15, 30);
    PrayerService.instance.debugSetNow(DateTime(2027, 1, 1, 15, 30));
    PrayerService.instance.compute();
  });

  testWidgets('the alerts page with four fires', (WidgetTester tester) async {
    final int now = DateTime(2027, 1, 1, 15, 30).millisecondsSinceEpoch;
    PrayerNotifications.instance.lastFired = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 6001,
        'title': 'صلِّ على النبي',
        'outcome': 'posted',
        'channel': 'app.iqra.salawat.v1',
        'armed': now - 6 * 60000,
        'fired': now - 6 * 60000 + 800,
        'lateMs': 800,
      },
      <String, dynamic>{
        'id': 5011,
        'title': 'آية صلاة العصر',
        'outcome': 'posted',
        'armed': now - 95 * 60000,
        'fired': now - 95 * 60000 + 1300,
        'lateMs': 1300,
      },
      <String, dynamic>{
        'id': 5010,
        'title': 'آية صلاة الظهر',
        'outcome': 'channel',
        'channel': 'app.iqra.daily.v2',
        'armed': now - 240 * 60000,
        'fired': now - 240 * 60000 + 400,
        'lateMs': 400,
      },
      <String, dynamic>{
        'id': 301,
        'title': 'العصر',
        'outcome': 'permission',
        'armed': now - 420 * 60000,
        'fired': now - 420 * 60000 + 200,
        'lateMs': 200,
      },
    ];
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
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
          textDirection: Tr.dir,
          child: w ?? const SizedBox.shrink(),
        ),
        home: const AlertsPage(),
      ),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d != null && d.trim().isNotEmpty && d.contains(':')) {
        // ignore: avoid_print
        print('LINE "${d.length > 120 ? '${d.substring(0, 120)}…' : d}"');
      }
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/alerts-fires-1.3.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT /downloads/alerts-fires-1.3.png');
    });
  });
}
