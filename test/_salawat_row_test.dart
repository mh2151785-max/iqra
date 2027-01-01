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
import 'package:iqra/ui/home_ayah_card.dart' show HomeAyahCard;
import 'package:iqra/ui/home_page.dart' show HomePage, loadSurahNames;
import 'package:iqra/ui/widgets.dart' show IqraCard, PrayerHero, PrayerStrip, SectionHeader;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/adhkar_page.dart' show AdhkarPage, TasbihPage;
import 'package:iqra/ui/more_page.dart' show MorePage;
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



  testWidgets('the salawat row plays, stops, and does not double-start',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final List<String> calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        calls.add(call.method);
        if (call.method == 'adhanPlaying') return false;
        if (call.method == 'heading') return 0.0;
        return true;
      },
    );
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AlertsPage(),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    for (int i = 0;
        i < 8 && find.text('الصلاة على النبي').evaluate().isEmpty;
        i++) {
      await tester.fling(
          find.byType(ListView).first, const Offset(0, -600), 2000);
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(milliseconds: 300));
    // The section header and the card's own title carry the same words, so the
    // card is found by its own door line instead: «المواعيد والإعدادات» is in
    // the card and nowhere else.
    final Finder card = find
        .ancestor(
            of: find.text('المواعيد والإعدادات'),
            matching: find.byType(IqraCard))
        .first;
    // ignore: avoid_print
    print('CARD_PLAY_IN_CARD='
        '${find.descendant(of: card, matching: find.byIcon(Icons.play_circle_outline)).evaluate().length}');
    await tester.ensureVisible(card);
    await tester.pump(const Duration(milliseconds: 200));
    // The player is not on the card any more: it lives on the screen the card
    // opens (a0b1e81, 29 December, "salawat player only in the card's settings").
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final Finder play =
        find.widgetWithText(OutlinedButton, 'اسمع الصوت');
    // ignore: avoid_print
    print('SETTINGS_PLAY_BUTTONS=${play.evaluate().length}');
    expect(play, findsOneWidget, reason: 'the settings page carries the player');
    await tester.tap(play);
    await tester.pump(const Duration(milliseconds: 120));
    final int previews =
        calls.where((String c) => c == 'previewSalawat').length;
    // ignore: avoid_print
    print('AFTER_TAP_1 previews=$previews calls=${calls.join(",")}');
    // While it plays the button is the stop, so a second tap cannot start it
    // again - that is the double-start this case exists to rule out.
    final Finder stop =
        find.widgetWithText(OutlinedButton, 'أوقف الصوت');
    // ignore: avoid_print
    print('STOP_BUTTONS=${stop.evaluate().length}');
    expect(stop, findsOneWidget, reason: 'a playing preview shows the stop');
    await tester.tap(stop);
    await tester.pump(const Duration(milliseconds: 120));
    final int stops = calls.where((String c) => c == 'stopAdhan').length;
    // ignore: avoid_print
    print('AFTER_TAP_2 previews=$previews stops=$stops calls=${calls.join(",")}');
    expect(previews, 1, reason: 'one tap starts one preview, not two');
    expect(stops, 1, reason: 'the stop reaches the platform');
  });
}
