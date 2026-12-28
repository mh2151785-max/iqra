// Fifty taps with nothing awaited between them count fifty.
//
// The counter used to read the count from the store, add one, and write it back
// on every tap. A tap that arrived before the previous write landed read the old
// number and overwrote it: thirty-three fast taps counted as one. The count now
// moves in memory and the store is written when the tapping stops.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/adhkar_page.dart';

Future<void> _font(String family, String path) async {
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(rootBundle.load(path)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font(IqraFonts.mushaf, 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf');
    await _font('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'tasbihDhikr': 'سبحان الله',
      'tasbihCount': 0,
      'tasbihTarget': 33,
      'tasbihHaptic': false,
    });
    await Settings.instance.init();
  });

  testWidgets('fifty taps with no await between them count fifty',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const TasbihPage(),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    final Finder dial = find.byType(AnimatedScale);
    expect(dial, findsOneWidget);
    final Offset centre = tester.getCenter(dial);

    for (int i = 0; i < 50; i++) {
      await tester.tapAt(centre);
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(Settings.instance.tasbihCount, 50);
    expect(find.text(Settings.instance.n(50)), findsOneWidget);

    await Settings.instance.flushTasbih();
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('tasbihCount'), 50);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a reset still writes through at once', (WidgetTester tester) async {
    await Settings.instance.setTasbih('سبحان الله', 12, 33);
    expect(Settings.instance.tasbihCount, 12);
    await Settings.instance.setTasbih('سبحان الله', 0, 33);
    expect(Settings.instance.tasbihCount, 0);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('tasbihCount'), 0);
  });
}
