// The reading card under the tap rule.
//
// A card that shows its own button is not itself a tap target: a tap on the
// card's body must not open the reader, and a tap on its button must. The card
// used to answer both, which meant a tap on the title left the screen the
// person was reading.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/ui/mushaf_pagination.dart' show MushafLayout;
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/widgets.dart';
import 'package:iqra/ui/widgets.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('IBMPlexSansArabic', <String>[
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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await DailyHifz.instance.markShown(DateTime.now());
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await MushafLayout.instance.load();
    // A position that exists, so the card offers «متابعة» and its button has
    // somewhere to go: the rule has to hold on the card a reader actually has.
    await Settings.instance.setReadingPosition(49, 2, 12);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  Widget app() => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(
          tone: IqraPageTone.byName(Settings.instance.pageTone),
        ),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const RootShell(),
      );

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the reading card does not navigate; its button does',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 200));
    await settle(tester, 400);
    await tester.pump(const Duration(milliseconds: 300));

    final Finder button = find.widgetWithText(FilledButton, 'متابعة');
    expect(button, findsOneWidget, reason: 'the card must show its button');

    // The card's own body, away from the button: the title line.
    final Finder title = find.text('متابعة القراءة');
    expect(title, findsWidgets);

    // A tap on the card's body must not open the reader.
    final Finder card = find
        .ancestor(of: button, matching: find.byType(IqraCard))
        .first;
    // The button sits at the trailing edge, which is the left in this
    // direction: the body tap goes to the other edge, on the title side.
    final Offset cardTopRight = tester.getTopRight(card);
    final Size cardSize = tester.getSize(card);
    await tester.tapAt(Offset(cardTopRight.dx - 24, cardTopRight.dy + 24));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester, 200);
    expect(find.byType(ReaderPage), findsNothing,
        reason: 'a tap on the card body opened the reader');
    // ignore: avoid_print
    print('BODY TAP ok: no reader. card=${cardSize.width}x${cardSize.height}');

    // The button still opens it.
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester, 400);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ReaderPage), findsOneWidget,
        reason: 'the card button must open the reader');
    // ignore: avoid_print
    print('BUTTON TAP ok: reader open');
    PrayerService.instance.disposeTicker();
  });
}
