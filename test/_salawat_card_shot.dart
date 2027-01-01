// Does the shipped salawat card actually show a play button?
//
// The _salawat_row_test harness taps Icons.play_circle_outline inside the card
// and finds none. This renders the real AlertsPage from the real tree, scrolls
// to the salawat row, counts the play and stop icons inside that card, and
// shoots it. Then it opens the card's settings page, where the player may live,
// and counts the same icons there.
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
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart' show AlertsPage;
import 'package:iqra/ui/salawat_design.dart' show SalawatSettingsPage;
import 'package:iqra/ui/widgets.dart' show IqraCard;
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;

Future<void> _font(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _fontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IqraNaskh',
        <String>['packages/iqra_theme/fonts/IqraNaskh-Regular.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _fontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 29, 7, 18);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 29, 7, 18));
    PrayerService.instance.compute();
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await DailyHifz.instance.markShown(DateTime(2026, 12, 29, 7, 18));
  });

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    final RenderRepaintBoundary b =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image img = await b.toImage(pixelRatio: 2);
    final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  testWidgets('the salawat card as shipped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        if (call.method == 'adhanPlaying') return false;
        if (call.method == 'heading') return 0.0;
        return true;
      },
    );
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const AlertsPage(),
      ),
    ));
    await settle(tester);
    for (int i = 0;
        i < 8 && find.text('الصلاة على النبي').evaluate().isEmpty;
        i++) {
      await tester.fling(
          find.byType(ListView).first, const Offset(0, -600), 2000);
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(milliseconds: 300));
    final Finder header = find.text('الصلاة على النبي');
    // ignore: avoid_print
    print('ROW_FOUND=${header.evaluate().isNotEmpty}');
    if (header.evaluate().isEmpty) return;
    final Finder cardF =
        find.ancestor(of: header.last, matching: find.byType(IqraCard));
    // ignore: avoid_print
    print('CARD_ANCESTORS=${cardF.evaluate().length}');
    if (cardF.evaluate().isEmpty) {
      await shoot(tester, key, 'salawat-card-nocard');
      return;
    }
    final Finder card = cardF.first;
    // ignore: avoid_print
    print('CARD_PLAY=${find.descendant(of: card, matching: find.byIcon(Icons.play_circle_outline)).evaluate().length} '
        'CARD_STOP=${find.descendant(of: card, matching: find.byIcon(Icons.stop_circle_outlined)).evaluate().length} '
        'CARD_ANY_PLAY=${find.descendant(of: card, matching: find.byIcon(Icons.play_arrow)).evaluate().length}');
    final Rect r = tester.getRect(card);
    // ignore: avoid_print
    print('CARD_RECT L${r.left.round()} T${r.top.round()} R${r.right.round()} B${r.bottom.round()}');
    await tester.ensureVisible(card);
    await tester.pump(const Duration(milliseconds: 200));
    await shoot(tester, key, 'salawat-card');
    // ignore: avoid_print
    print('SHOT salawat-card');
  });

  testWidgets('the card settings page', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        if (call.method == 'adhanPlaying') return false;
        if (call.method == 'heading') return 0.0;
        return true;
      },
    );
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const SalawatSettingsPage(),
      ),
    ));
    await settle(tester);
    // ignore: avoid_print
    print('SETTINGS_PLAY=${find.byIcon(Icons.play_circle_outline).evaluate().length} '
        'SETTINGS_STOP=${find.byIcon(Icons.stop_circle_outlined).evaluate().length} '
        'SETTINGS_ARROW=${find.byIcon(Icons.play_arrow).evaluate().length}');
    await shoot(tester, key, 'salawat-settings');
    // ignore: avoid_print
    print('SHOT salawat-settings');
  });
}
