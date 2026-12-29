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
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/home_ayah_card.dart' show HomeAyahCard;
import 'package:iqra/ui/backup_page.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/home_page.dart' show HomePage, loadSurahNames;
import 'package:iqra/ui/widgets.dart' show IqraCard, PrayerHero, PrayerStrip, SectionHeader;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/adhkar_page.dart' show AdhkarPage, TasbihPage;
import 'package:iqra/ui/more_page.dart' show MorePage, DisplayPage;
import 'package:iqra/ui/daily_hifz_sheet.dart' show dailyHifzSheetForTest;
import 'package:iqra/ui/whats_new_page.dart' show WhatsNewPage;
import 'package:iqra/ui/guide_page.dart' show GuidePage;
import 'package:iqra/ui/help_page.dart' show HelpPage;
import 'package:iqra/ui/welcome_page.dart' show WelcomePage;
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage, ReaderPage, cacheSurahNames;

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


  Future<void> shot(WidgetTester tester, String name, Widget screen) async {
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
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(body: screen),
      ),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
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
    print('SHOT $name dir=${Tr.dir}');
  }

  testWidgets('english screens', (WidgetTester tester) async {
    await Settings.instance.setLanguage('en');
    await shot(tester, 'en_more', const MorePage());
    await shot(tester, 'en_alerts', const AlertsPage());
    await shot(tester, 'en_prayer', const PrayerPage());
    await shot(tester, 'en_home', const HomePage());
    await shot(tester, 'en_reader', const ReaderPage(page: 129));
    await shot(tester, 'en_help', const HelpPage());
    await shot(tester, 'en_khatma', const KhatmaPage());
    await shot(tester, 'en_backup', const BackupPage());
    await shot(tester, 'en_display', const DisplayPage());
    await Settings.instance.setLanguage('ar');
  });
}
