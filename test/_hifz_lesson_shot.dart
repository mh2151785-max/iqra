// The real lesson page, driven by taps, photographed at three points.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/hifz_lesson.dart';
import 'package:iqra/ui/hifz_lesson_page.dart';

const String _ayah =
    'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<void> shot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/lesson-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT /downloads/lesson-$name.png');
    });
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('lesson ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 16 * 3);
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark
              ? IqraTheme.dark(tone: IqraPageTone.night)
              : IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: Tr.dir,
            child: w ?? const SizedBox.shrink(),
          ),
          home: const HifzLessonPage(title: 'الملك · الآية ١', text: _ayah),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 60));
      await shot(tester, key, dark ? '1-listen-dark' : '1-listen');

      // hide, then reveal, then the quiz
      await tester.tap(find.text(Tr.t('أخفِ النص')));
      await tester.pump();
      await tester.tap(find.text(Tr.t('أظهر النص وقارن')));
      await tester.pump();
      await tester.tap(find.text(Tr.t('اختبر نفسك')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await shot(tester, key, dark ? '2-quiz-dark' : '2-quiz');

      // one right word and one wrong one, then check
      final HifzLesson plan = HifzLesson(text: _ayah);
      final List<int> blanks = plan.blanks;
      final String rightWord = plan.words[blanks.first];
      await tester.tap(find.text(rightWord).first);
      await tester.pump();
      await tester.tap(find.text(Tr.t('تحقق من إجابتي')), warnIfMissed: false);
      await tester.pump();
      await shot(tester, key, dark ? '3-placed-dark' : '3-placed');
    });
  }
}
