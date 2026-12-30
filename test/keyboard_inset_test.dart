// The keyboard, and what it is allowed to move.
//
// The owner, 30 December, on 1.3.26: «لو بكتب ملاحظة في القرآن أو بكتب الذكر في
// المسبحة، فطبيعي بيطلع معايا كيبورد الهاتف، برضه الشاشة راح زي بتتقص وبتطلع
// معايا لفوق شوية، وبعد ما أكتب وأسجل بترجع طبيعية». The scaffold was resizing
// its body to the keyboard, so the printed page re-fitted itself in a shorter
// box and the counter slid up. The page stays where it is; the field rises.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/adhkar_page.dart' show TasbihPage;
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;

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
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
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
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: page,
    ));
    await settle(tester, 900);
  }

  testWidgets('the mushaf page does not resize for the keyboard',
      (WidgetTester tester) async {
    await pumpPage(tester, const ReaderPage(page: 128));
    expect(MushafLayout.instance.ready, isTrue);
    final Size before = tester.getSize(find.byType(PageView));
    // The keyboard, as the platform reports it: 300 dp of inset at the bottom.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
    await tester.pump(const Duration(milliseconds: 200));
    await settle(tester, 300);
    final Size after = tester.getSize(find.byType(PageView));
    // ignore: avoid_print
    print('KEYBOARD reader before=$before after=$after');
    expect(after, before,
        reason: 'the printed page keeps its box while a note is written');
    tester.view.resetViewInsets();
  });

  testWidgets('the counter does not slide up for the keyboard',
      (WidgetTester tester) async {
    await pumpPage(tester, const TasbihPage());
    final Rect before = tester.getRect(find.text('الذكر والهدف'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
    await tester.pump(const Duration(milliseconds: 200));
    await settle(tester, 300);
    final Rect after = tester.getRect(find.text('الذكر والهدف'));
    // ignore: avoid_print
    print('KEYBOARD tasbih before=${before.top} after=${after.top}');
    expect(after.top, before.top,
        reason: 'the counter stays put and the field rises over the keyboard');
    tester.view.resetViewInsets();
  });

}
