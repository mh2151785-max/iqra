// One verse, one reference line.
//
// The card and the message page show the same ayah two taps apart. If they
// build the line separately they can disagree on the digits or the separator,
// and the reader is told two different things about one verse - which is
// exactly what happened once: «٨٢» on the card and «82» on the page.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/ui/daily_message_page.dart';
import 'package:iqra/ui/home_ayah_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    // The test binding's own locale is English; this file is about the Arabic
    // reference line, so the reader it describes is reading in Arabic.
    Settings.instance.language = 'ar';
    await Content.instance.init();
  });

  test('the reference is Arabic-Indic in both languages', () {
    expect(ayahReference('الإسراء', 82), 'الإسراء | الآية ٨٢');
    Settings.instance.language = 'en';
    expect(ayahReference('الإسراء', 82), 'الإسراء | Verse ٨٢',
        reason: 'an ayah number is content, and content keeps the mushaf digits');
    Settings.instance.language = 'ar';
  });

  testWidgets('the card and the page print the same reference',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final Ayah? got = await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(17, 82));
    final Ayah a = got!;
    final String expected = ayahReference('الإسراء', 82);
    expect(expected, contains('٨٢'));

    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: HomeAyahCard(
          text: a.text,
          surahName: 'الإسراء',
          ayahNumber: 82,
          caption: 'قبل النوم',
        ),
      ),
    ));
    await tester.pump();
    expect(find.text(expected), findsOneWidget,
        reason: 'the card prints the shared reference');

    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: DailyMessagePage(
        message: DailyMessage(
          slot: MessageSlot.isha,
          ayah: AyahRef(17, 82),
          dayKey: '2026-12-26',
          index: 0,
        ),
        text: a.text,
        reference: 'ignored for an ayah',
        surahName: 'الإسراء',
        ayah: a,
      ),
    ));
    await tester.pump();
    expect(find.text(expected), findsOneWidget,
        reason: 'the page prints the same reference, not its own');
    expect(find.textContaining('82'), findsNothing,
        reason: 'Western digits must not appear on the reference line');
  });
}
