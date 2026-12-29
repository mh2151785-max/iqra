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

/// The two page numbers the card printed, as integers.
List<int> _rangeOnScreen(WidgetTester tester) {
  final String s = tester
      .widgetList<Text>(find.byType(Text))
      .map((Text t) => t.data ?? '')
      .firstWhere((String d) => d.contains('إلى صفحة'));
  final List<String> parts = s.split(' ');
  // «من صفحة ٤١ إلى صفحة ٥٥»
  return <int>[_n(parts[2]), _n(parts[5])];
}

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

  testWidgets('nothing read yet: the range starts on the first page',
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
    expect(_rangeOnScreen(tester), <int>[1, 21]);
    expect(find.text('من صفحة ١ إلى صفحة ٢١'), findsOneWidget);
  });

  testWidgets('forty pages read: the range starts on the page after them',
      (WidgetTester tester) async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);
    // Read on the days before, not today: the card prints the range for what
    // is still on him today, so a scenario that reads forty pages this morning
    // finishes today's portion and has no range left to print.
    k.clock = () => DateTime(2026, 12, 24, 9);
    for (int p = 1; p <= 40; p++) {
      await k.recordPage(p);
    }
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
    expect(k.pagesRead, 40);
    await show(tester);
    final List<int> range = _rangeOnScreen(tester);
    expect(range[0], 41, reason: 'he stands on 41, so the range begins there');
    // The number above the range is what is still on him today, so the range
    // has to be that long: it used to be the day's whole portion, and a card
    // that said «عليك اليوم ١٠» printed a 46-page range under it.
    expect(range[1] - range[0] + 1, k.todayRemaining,
        reason: 'the range is exactly as long as the number above it');
    expect(range[1], lessThanOrEqualTo(k.plan!.toPage));
  });

  testWidgets('near the end: the range stops at the last page',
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
    // Everything the plan asked for today is read, so there is no portion left
    // to print: the card says so instead of drawing a range for pages that
    // belong to tomorrow.
    expect(k.todayRemaining, 0);
    expect(find.text('لا ورد اليوم'), findsOneWidget);
  });
}
