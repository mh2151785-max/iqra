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



  testWidgets('the fifth adhan and the salawat both play',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final List<MethodCall> calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        calls.add(call);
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

    // 1. The fifth adhan. Its row is inside «صوت الأذان», which opens collapsed;
    // the fifth recording is the owner's own file, so all five rows play.
    await tester.scrollUntilVisible(find.text('صوت الأذان'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('صوت الأذان'));
    await tester.pump(const Duration(milliseconds: 300));
    final Finder adhanPlays = find.descendant(
        of: find.byType(AdhanSoundsCard),
        matching: find.byIcon(Icons.play_circle_outline));
    // ignore: avoid_print
    print('ADHAN_PLAY_BUTTONS=${adhanPlays.evaluate().length}');
    expect(adhanPlays, findsNWidgets(5),
        reason: 'all five recordings ship and every row plays');
    await tester.tap(adhanPlays.last);
    await tester.pump(const Duration(milliseconds: 200));
    final Iterable<MethodCall> adhan =
        calls.where((MethodCall c) => c.method == 'previewAdhan');
    // ignore: avoid_print
    print('PREVIEW_ADHAN=${adhan.isEmpty ? 'NONE' : adhan.last.arguments}');
    expect(adhan, isNotEmpty, reason: 'the fifth row reaches the platform');
    // Stop it: a preview left running keeps a poll timer alive, and a pending
    // timer fails the test for a reason that has nothing to do with the wiring.
    final Finder adhanStops = find.descendant(
        of: find.byType(AdhanSoundsCard),
        matching: find.byIcon(Icons.stop_circle_outlined));
    if (adhanStops.evaluate().isNotEmpty) {
      await tester.tap(adhanStops.first);
      await tester.pump(const Duration(milliseconds: 200));
    }
    calls.clear();

    // 2. The salawat. The card carries no player; its screen does.
    // The way into the card is its own line, which is inside it and nowhere
    // else: the section header carries the same title words as the card, and
    // scrolling to a `.last` finder throws while nothing matches yet.
    await tester.scrollUntilVisible(find.text('المواعيد والإعدادات'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final Finder card = find
        .ancestor(
            of: find.text('المواعيد والإعدادات'),
            matching: find.byType(IqraCard))
        .first;
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final Finder salawatPlay =
        find.widgetWithText(OutlinedButton, 'اسمع الصوت');
    // ignore: avoid_print
    print('SALAWAT_PLAY_BUTTONS=${salawatPlay.evaluate().length}');
    expect(salawatPlay, findsOneWidget);
    await tester.tap(salawatPlay);
    await tester.pump(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('SALAWAT_CALLS=${calls.map((MethodCall c) => c.method).join(',')}');
    expect(calls.where((MethodCall c) => c.method == 'previewSalawat'),
        isNotEmpty,
        reason: 'the salawat preview reaches the platform');
    final Finder salawatStop =
        find.widgetWithText(OutlinedButton, 'أوقف الصوت');
    if (salawatStop.evaluate().isNotEmpty) {
      await tester.tap(salawatStop);
      await tester.pump(const Duration(milliseconds: 200));
    }
  });
}
