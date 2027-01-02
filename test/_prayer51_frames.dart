// The prayer table at the two moments the audit named, so the row can be read
// rather than argued about: 13:00, when dhuhr used to say «انتهى», and 14:49,
// when it has really ended and asr has begun.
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
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    await Content.instance.init();
  });

  Future<void> shot(WidgetTester tester, String name, DateTime at) async {
    PrayerService.instance.debugSetNow(at);
    PrayerService.instance.compute();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: RepaintBoundary(key: key, child: const Scaffold(body: PrayerPage())),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    final Object? exc = tester.takeException();
    // ignore: avoid_print
    if (exc != null) print('EXC $name: $exc');
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('SHOT $name dhuhr=${PrayerService.instance.today[PrayerSlot.dhuhr]} '
        'asr=${PrayerService.instance.today[PrayerSlot.asr]}');
  }

  testWidgets('prayer 13:00', (WidgetTester tester) async {
    await shot(tester, 'p51-1-table-1300', DateTime(2027, 1, 2, 13, 0));
  });
  testWidgets('prayer 14:49', (WidgetTester tester) async {
    await shot(tester, 'p51-2-table-1449', DateTime(2027, 1, 2, 14, 49));
  });
}
