// The goal on the counter, after a dhikr is chosen.
//
// The owner, 30 December, on 1.3.26: «لما بختار ذكر أو ذكر آخر بكتبه بإيدي،
// مبيتسجلش، بيديني بدون هدف برضه». The dhikr was written to the store; the goal
// was carried over as it was, zero, so the counter kept saying «بدون هدف». This
// test walks the two paths he named - a chip in the sheet, and his own words in
// the free field - and then reopens the store as a restart would.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/adhkar_page.dart' show TasbihPage;

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    final Uint8List b = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(b.buffer))))
        .load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  Future<void> openPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const TasbihPage(),
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('الذكر والهدف'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a dhikr chosen with no goal gives the counter a goal',
      (WidgetTester tester) async {
    final Settings s = Settings.instance;
    await s.setTasbih('', 0, 0);
    await openPage(tester);
    expect(s.tasbihTarget, 0);
    await openSheet(tester);

    final Finder chip = find.descendant(
      of: find.byKey(const ValueKey<String>('tasbih-dhikr-choices')),
      matching: find.text('الحمد لله'),
    );
    expect(chip, findsOneWidget);
    await tester.tap(chip.first);
    await tester.pump(const Duration(milliseconds: 400));

    expect(s.tasbihDhikr, 'الحمد لله');
    expect(s.tasbihTarget, 33,
        reason: 'a chosen dhikr is a tasbih, and a tasbih is counted to a number');
    expect(find.textContaining('· بدون هدف ·'), findsNothing,
        reason: 'the counter must not say it has no goal once one is set');
  });

  testWidgets('a goal already set is kept when the words change',
      (WidgetTester tester) async {
    final Settings s = Settings.instance;
    await s.setTasbih('سبحان الله', 5, 99);
    await openPage(tester);
    await openSheet(tester);
    await tester.tap(find.descendant(
      of: find.byKey(const ValueKey<String>('tasbih-dhikr-choices')),
      matching: find.text('أستغفر الله'),
    ).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.tasbihDhikr, 'أستغفر الله');
    expect(s.tasbihTarget, 99, reason: 'only the words were changed');
    expect(s.tasbihCount, 5, reason: 'and the count is untouched');
  });

  testWidgets('a typed dhikr is saved with a goal and comes back after a restart',
      (WidgetTester tester) async {
    final Settings s = Settings.instance;
    await s.setTasbih('', 0, 0);
    await openPage(tester);

    await openSheet(tester);
    await tester.tap(find.text('ذكر آخر…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    const String typed = 'سبحان الله وبحمده سبحان الله العظيم';
    await tester.enterText(find.byType(TextField), typed);
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(s.tasbihDhikr, typed);
    expect(s.tasbihTarget, 33, reason: 'his own dhikr gets a goal too');

    // A restart: the store is read again from what was written.
    await s.init();
    expect(s.tasbihDhikr, typed, reason: 'the dhikr survives a restart');
    expect(s.tasbihTarget, 33, reason: 'and so does the goal');
  });
}
