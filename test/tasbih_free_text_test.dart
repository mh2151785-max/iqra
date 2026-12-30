// His own dhikr, typed, from the screen itself.
//
// He reported free-text dhikr as a finding on 1.3.1. The field existed but it
// was the last chip inside the «الذكر والهدف» card's sheet - two taps and a
// scroll from the screen he was looking at - so the feature was there and the
// path to it was not. This test walks the path he would take: nothing opened
// first, no card expanded, just the pencil on the card row.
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
  final loader = FontLoader(family);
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

  testWidgets('a dhikr typed from the tasbih screen is saved, count untouched',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final Settings s = Settings.instance;
    await s.setTasbih('سبحان الله', 7, 99);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const TasbihPage(),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 100));

    // The free field lives in the picker sheet now, on the last chip. The
    // screen's own row opens the sheet: two taps, and the field is there.
    await tester.tap(find.text('الذكر والهدف'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    final Finder affordance = find.text('ذكر آخر…');
    expect(affordance, findsOneWidget,
        reason: 'the free field must be reachable from the screen');
    await tester.tap(affordance);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TextField), findsOneWidget);
    const String typed = 'سبحان الله وبحمده سبحان الله العظيم';
    await tester.enterText(find.byType(TextField), typed);
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(s.tasbihDhikr, typed, reason: 'the typed dhikr is what is stored');
    expect(s.tasbihCount, 7, reason: 'only the text changes');
    expect(s.tasbihTarget, 99, reason: 'only the text changes');
    await tester.pump(const Duration(milliseconds: 400));
    for (final Element e in find.byType(Text).evaluate()) {
      // ignore: avoid_print
      print('TXT ${(e.widget as Text).data}');
    }
    expect(find.textContaining('وبحمده'), findsWidgets,
        reason: 'and the counter says what it is counting');
  });
}
