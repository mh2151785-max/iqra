// Clean 1080x2340 frames of the real app for a promo video: no status bar, no
// harness chrome, the widget tree exactly as a person sees it.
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
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/shell.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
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
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    Settings.instance.themeMode = ThemeMode.light;
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
    // A khatma in progress, so the home card and the khatma page have something
    // to say. Real state, not a mock.
    await Khatma.instance.start(fromPage: 1, toPage: 604, days: 30);
    // A reading position, so the home reading card is alive the way it is for
    // anyone who has opened the mushaf.
    await Settings.instance.setReadingPosition(293, 18, 10);

    // The platform's own answers, as a phone that has granted notifications
    // gives them. A user in this state sees exactly this frame; the harness
    // default is a phone that has never been asked, which is why the alerts
    // card showed a warning.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        switch (call.method) {
          case 'status':
            return <String, dynamic>{
              'notifications': true,
              'exact': true,
              'channelOff': false,
            };
          case 'armed':
            return <String, dynamic>{
              'stored': 5,
              'armed': 5,
              'held': 5,
              'next': DateTime(2026, 12, 26, 14, 44).millisecondsSinceEpoch,
            };
        }
        return null;
      },
    );
    // What main() does at startup: ask the platform once. The harness never
    // runs main(), which is why the alerts card read as a warning.
    await PrayerNotifications.instance.refreshPermissions();
    await PrayerNotifications.instance.refreshArmed();
  });

  Future<void> shoot(WidgetTester tester, String name, Widget home,
      {bool shell = false, int tab = 0}) async {
    // 1080x2340 pixels at 3x: a 360x780 dp phone, the commonest portrait frame.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          padding: EdgeInsets.zero,
          viewPadding: EdgeInsets.zero,
          textScaler: TextScaler.noScaling,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: RepaintBoundary(key: key, child: home),
    ));
    if (shell) {
      RootShell.tab.value = tab;
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/promo-$name.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('home', (WidgetTester tester) async {
    await shoot(tester, '1-home', const RootShell(), shell: true, tab: 0);
  });

  testWidgets('reader 2', (WidgetTester tester) async {
    await shoot(tester, '2-reader-p2', const ReaderPage(page: 2));
  });

  testWidgets('reader 604', (WidgetTester tester) async {
    await shoot(tester, '2-reader-p604', const ReaderPage(page: 604));
  });

  testWidgets('prayer', (WidgetTester tester) async {
    await shoot(tester, '3-prayer', const RootShell(), shell: true, tab: 1);
  });

  testWidgets('adhkar', (WidgetTester tester) async {
    await shoot(tester, '4-adhkar', const RootShell(), shell: true, tab: 3);
  });

  testWidgets('khatma', (WidgetTester tester) async {
    await shoot(tester, '5-khatma', const KhatmaPage());
  });
}
