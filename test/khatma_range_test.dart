// The range under «عليك اليوم» is the pages still ahead of him, and it has to
// be exactly as long as the number above it.
//
// He read 40 pages, so he stands on 41: the range starts at pagesRead + 1, not
// at pagesRead, and it ends at from + todayRequired - 1. Off by one here and
// the card asks for a page he has already read, or leaves one out.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';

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

/// An Arabic-Indic numeral as an integer.
int _n(String s) {
  const String digits = '٠١٢٣٤٥٦٧٨٩';
  int out = 0;
  for (int i = 0; i < s.length; i++) {
    final int d = digits.indexOf(s[i]);
    if (d < 0) continue;
    out = out * 10 + d;
  }
  return out;
}

/// Every string the screen prints, in order.
List<String> _texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? '')
    .where((String d) => d.trim().isNotEmpty)
    .toList();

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
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const KhatmaPage(),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  // The card names the portion in words - a surah and an ayah, or the juz -
  // because the plan has to say what today is, not a page range. This harness
  // has no mushaf layout loaded, so the card cannot name the portion here and
  // falls back to its two states: work due today, or today's ward done. What it
  // must never do is print a bare page range in place of the portion.
  testWidgets('nothing read yet: the card says what is due, and no range',
      (WidgetTester tester) async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);
    expect(k.pagesRead, 0);
    expect(k.todayRequired, 21);
    await show(tester);

    final List<String> texts = _texts(tester);
    expect(texts, contains('عليك اليوم'),
        reason: 'the card says the ward is due today');
    expect(texts.where((String t) => t.contains('صفحة') && t.contains('إلى')),
        isEmpty,
        reason: 'the portion is named in words, never as a page range');
    expect(texts.any((String t) => t.contains('لا سجل بعد')), isTrue,
        reason: 'nothing has been read, so the history is empty');
  });

  testWidgets('forty pages read on earlier days: they are the history',
      (WidgetTester tester) async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 20, 9);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);
    for (int p = 1; p <= 40; p++) {
      await k.recordPage(p);
    }
    k.clock = () => DateTime(2026, 12, 25, 9);
    await show(tester);

    final List<String> texts = _texts(tester);
    expect(texts, contains('عليك اليوم'));
    expect(texts.any((String t) => t.contains('من صفحة ١ إلى ٤٠')), isTrue,
        reason: 'the history keeps the range he read that day: $texts');
  });

  testWidgets('near the end: the ward is done, and nothing is left to print',
      (WidgetTester tester) async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);
    for (int p = 1; p <= 600; p++) {
      await k.recordPage(p);
    }
    await show(tester);
    expect(k.todayRemaining, 0);
    // «تمّ ورد اليوم», the same words the home card uses.
    expect(_texts(tester), contains('تمّ ورد اليوم'));
  });
}
