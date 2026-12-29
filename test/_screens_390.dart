// The app's main screens at the video's own logical size: 390 x 844 dp, so a
// screenshot can be laid beside a frame from the owner's recording at the same
// scale and measured in the same pixels.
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
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/home_page.dart' show HomePage, loadSurahNames;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/adhkar_page.dart' show AdhkarPage, TasbihPage;
import 'package:iqra/ui/more_page.dart' show MorePage;
import 'package:iqra/ui/daily_hifz_sheet.dart' show dailyHifzSheetForTest;
import 'package:iqra/ui/whats_new_page.dart' show WhatsNewPage;
import 'package:iqra/ui/welcome_page.dart' show WelcomePage;
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage, cacheSurahNames;

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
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
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 29, 7, 18);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 29, 7, 18));
    PrayerService.instance.compute();
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await Settings.instance.setReadingPosition(129, 6, 9);
    await loadSurahNames();
    // The day's sheet would sit over the first tab and dim it; the shots are
    // of the screens, not of the sheet.
    await DailyHifz.instance.markShown(DateTime(2026, 12, 29, 7, 18));
  });

  Future<void> shoot(WidgetTester tester, String name, Widget screen,
      {bool scaffold = true, String? tapText}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: scaffold ? Scaffold(body: screen) : screen,
      ),
    ));
    // The screens read their counts from the database; the futures need real
    // time to settle, and each one needs a frame to show its result.
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3.0);
      final ByteData? data =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/d390/$name.png').writeAsBytesSync(
          data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    });
    // ignore: avoid_print
    print('SHOT $name');
  }

  testWidgets('screens at the video size', (WidgetTester tester) async {
    Directory('/downloads/d390').createSync(recursive: true);
    await shoot(tester, 'prayer', const PrayerPage());
    await shoot(tester, 'quran', const QuranPage());
    await shoot(tester, 'home', const HomePage());
    await shoot(tester, 'shell', const RootShell(), scaffold: false);
    await shoot(tester, 'adhkar', const AdhkarPage());
    await shoot(tester, 'tasbih', const TasbihPage());
    await shoot(tester, 'more', const MorePage());
    await shoot(tester, 'whatsnew', const WhatsNewPage());
    await shoot(tester, 'welcome', WelcomePage(onStart: () {}), scaffold: false);
    // The session is read off the database, so it needs real async time.
    HifzSession? sess;
    await tester.runAsync(() async {
      sess = await DailyHifz.instance.session(DateTime(2026, 12, 29, 7, 18));
    });
    final HifzSession? s = sess;
    if (s != null) {
      await shoot(tester, 'sheet_ayah',
          dailyHifzSheetForTest(
              session: s, now: DateTime(2026, 12, 29, 7, 18)));
      await shoot(tester, 'sheet_done',
          dailyHifzSheetForTest(
              session: s, now: DateTime(2026, 12, 29, 7, 18)),
          tapText: 'حفظته');
    }
    // Every screen as the app shows it, inside the shell, so the bottom bar is
    // in frame the way it is in the recording.
    for (final (int i, String n) in <(int, String)>[
      (0, 'shell_home'),
      (1, 'shell_prayer'),
      (2, 'shell_quran'),
      (3, 'shell_adhkar'),
      (4, 'shell_more'),
    ]) {
      RootShell.tab.value = i;
      await shoot(tester, n, const RootShell(), scaffold: false);
    }
    // The shell arms a periodic tick; let one cycle fire so the test does not
    // end with a timer pending.
    await tester.pump(const Duration(seconds: 61));
    addTearDown(tester.view.reset);
  });
}
