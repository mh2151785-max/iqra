import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/adhkar_page.dart';

Future<void> _font(String f, String p) async {
  final FontLoader l = FontLoader(f)..addFont(Future<ByteData>.value(rootBundle.load(p)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _font(IqraFonts.mushaf, 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf');
    await _font('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  testWidgets('dbg', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final Settings s = Settings.instance;
    await s.setTasbih('', 5, 33);
    s.tasbihHaptic = false;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl, child: w ?? const SizedBox.shrink()),
      home: const TasbihPage(),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('BEFORE count=${s.tasbihCount} text5=${find.text('٥').evaluate().length} '
        'scale=${find.byType(AnimatedScale).evaluate().length}');
    await tester.tap(find.text('الذكر والهدف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print('SHEET open barrier=${find.byType(ModalBarrier).evaluate().length}');
    await tester.tap(find.text('بدون ذكر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // ignore: avoid_print
    print('PICKED dhikr="${Settings.instance.tasbihDhikr}" count=${Settings.instance.tasbihCount}');
    await tester.tapAt(const Offset(195, 80));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // ignore: avoid_print
    print('AFTER CLOSE barrier=${find.byType(ModalBarrier).evaluate().length}');
    final Offset c = tester.getCenter(find.text('٥'));
    final HitTestResult r = HitTestResult();
    tester.binding.hitTestInView(r, c, tester.view.viewId);
    final List<String> names = <String>[
      for (final HitTestEntry e in r.path.take(6)) e.target.runtimeType.toString()
    ];
    // ignore: avoid_print
    print('HIT $names');
    // ignore: avoid_print
    print('CENTER $c scaleRect=${tester.getRect(find.byType(AnimatedScale))}');
    await tester.tapAt(c);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // ignore: avoid_print
    print('AFTER count=${s.tasbihCount}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
