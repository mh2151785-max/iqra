// The pill that takes the reader back to the reciting ayah.
//
// The owner tapped it on 27 December and the bars went up and down instead:
// «لما بدوس علي ديه مبتوجهنيش للصفحه الي التلاوه شغاله فيها وبتفتح البانريني الي
// فوق والي تحت وده صح بس مفروض الزر ده يبقي منفرد اول ما ادوس عليه يوديني علي
// متابعة التلاوه». The cause was where it lived: inside the page, under the
// full-screen layer that toggles the bars, so the layer's tap recogniser was
// first on the hit path and won the gesture. It is in the chrome's foreground
// slot now, above that layer, and this test holds both halves of the fix - it
// moves the page, and it does not touch the bars.
//
// Run: flutter test test/recitation_pill_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/reader_chrome.dart';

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
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  void installTimings(int surah, String name) {
    AudioService.instance.debugInstallTimings(
      rec: const Recitation(
        id: 1,
        name: 'اختبار',
        style: '',
        base: 'https://example.invalid/',
        filePattern: '{surah:03d}.mp3',
        hostCode: '',
      ),
      surahNo: surah,
      name: name,
      parsed: <AyahTiming>[
        for (int i = 1; i <= 6; i++) AyahTiming(i, (i - 1) * 8000, i * 8000),
      ],
    );
    AudioService.instance.debugSetPlaying(true);
  }

  Future<void> openReader(WidgetTester tester, {int page = 1}) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: ReaderPage(page: page),
    ));
    await settle(tester, 900);
  }

  int currentPage(WidgetTester tester) {
    final PageController c =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    return (c.page ?? 0).round() + 1;
  }

  testWidgets('the pill follows the recitation and leaves the bars alone',
      (WidgetTester tester) async {
    await openReader(tester, page: 1);
    installTimings(36, 'يس');
    AudioService.instance.followRequest.value = 36;
    await settle(tester, 600);
    // The player's first report after play(): position zero, which is ayah 1.
    // Without it the reader knows the surah but not the ayah, and there is no
    // reciting page to come back to.
    AudioService.instance.debugPosition(Duration.zero);
    await settle(tester, 600);
    await tester.pumpAndSettle();

    final int recitingPage = MushafLayout.instance.pageOfAyah(36, 1);
    expect(currentPage(tester), recitingPage);

    // The hand takes the page back: following stops and the pill appears.
    await tester.drag(find.byType(PageView), const Offset(330, 0));
    await tester.pumpAndSettle();
    await settle(tester, 400);
    final int away = currentPage(tester);
    // ignore: avoid_print
    print('PILL dbg away=$away playing=${AudioService.instance.isPlaying} '
        'highlight=${AudioService.instance.hasHighlight} '
        'surah=${AudioService.instance.surah} '
        'buttons=${tester.widgetList(find.byType(TextButton)).length} '
        'texts=${tester.widgetList<Text>(find.byType(Text)).map((Text t) => t.data).where((String? d) => d != null && d.contains('تلاوة')).toList()}');
    expect(away, isNot(recitingPage));
    expect(find.textContaining('متابعة التلاوة'), findsOneWidget);
    // The number is the recitation's page, not the reader's, so the pill names
    // the verse it is on: surah, then ayah, then page. «صفحة ٢» alone, with the
    // reader standing on page fifty-eight, read as the app losing his place.
    expect(
        find.text('متابعة التلاوة · '
            '${Content.instance.surahNameOf(36)} ١ · صفحة '
            '${Settings.instance.n(recitingPage)}'),
        findsOneWidget);

    // The bars down, which is how the reader sits while reading: one tap on
    // the page puts them away, and the pill is then the only control on it.
    //
    // Two taps at a fixed point used to do this, and the point was where the
    // pill sat in the layout before the chrome: the bars were part of the
    // Scaffold then and the page ended above the strip. The pill rides the
    // chrome's foreground layer now, so the taps name their target instead of
    // guessing at a pixel.
    await tester.tapAt(const Offset(195, 300));
    await tester.pumpAndSettle();
    await settle(tester, 300);
    final bool barsBefore =
        tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible;
    expect(barsBefore, isFalse, reason: 'the tap put the bars away');
    expect(barsBefore, isFalse, reason: 'the tap put the bars away');

    await tester.tap(find.textContaining('متابعة التلاوة'));
    await tester.pumpAndSettle();
    await settle(tester, 500);

    final bool barsAfter =
        tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible;
    // ignore: avoid_print
    print('PILL away=$away reciting=$recitingPage back=${currentPage(tester)} '
        'barsBefore=$barsBefore barsAfter=$barsAfter');
    expect(currentPage(tester), recitingPage,
        reason: 'the pill must take him to the page the recitation is on');
    expect(barsAfter, barsBefore,
        reason: 'the pill must not show or hide the bars');
    expect(find.textContaining('متابعة التلاوة'), findsNothing,
        reason: 'back on the reciting page, there is nothing to go back to');
  });
}
