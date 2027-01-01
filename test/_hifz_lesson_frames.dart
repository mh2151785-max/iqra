// The real lesson page, photographed at each of its six screens. Not a mockup:
// this pumps HifzLessonPage and taps through it.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/hifz_lesson.dart';
import 'package:iqra/ui/hifz_lesson_page.dart';

const double kW = 360;

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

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
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
        .load();
    await Content.instance.init();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await HifzSittings.instance.clearAll();
    // Five ayahs of Al-Mulk sat, a day apart, all due again on the day the
    // lesson counts as: the sixth is the new lesson, the last three are the
    // recent revision, and the first two are the rotation.
    final DateTime day = DateTime(2027, 1, 1);
    for (int i = 1; i <= 5; i++) {
      await HifzSittings.instance.save(
        67,
        i,
        HifzSitting(
          reviews: 1,
          lastDay: day.subtract(Duration(days: 6 - i)),
          nextDue: day,
        ),
      );
    }
  });

  for (final bool dark in <bool>[false, true]) {
    testWidgets('the real lesson ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(kW * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 12 * 3);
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
          home: HifzLessonPage(
            surah: 67,
            fromAyah: 1,
            toAyah: 8,
            title: 'الملك · الآيات ١–٨',
            today: DateTime(2027, 1, 1),
          ),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 120));

      Future<void> settle() async {
        for (int i = 0; i < 6; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 120)));
          await tester.pump(const Duration(milliseconds: 60));
        }
      }

      Future<void> tapText(String label) async {
        await tester.tap(find.text(label).first);
        await settle();
      }

      Future<void> shot(String name) async {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.runAsync(() async {
          final RenderRepaintBoundary b =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final ui.Image img = await b.toImage(pixelRatio: 3);
          final ByteData? png =
              await img.toByteData(format: ui.ImageByteFormat.png);
          final String path =
              '/downloads/lesson-$name${dark ? '-dark' : ''}.png';
          File(path).writeAsBytesSync(png!.buffer.asUint8List());
          // ignore: avoid_print
          print('SHOT $path');
        });
      }

      await shot('1-day');
      await tapText(Tr.t('ابدأ الدرس الجديد'));
      await shot('2-listen');

      await tapText(Tr.t('انتهيت من التكرار'));
      await tapText(Tr.t('كلمة واحدة'));
      await shot('3-recall');

      await tapText(Tr.t('أظهر الآية'));
      await tapText(Tr.t('اختبر نفسك'));
      await shot('4-test');

      await tapText(Tr.t('أكملت الآية'));
      // Mark a word in the middle of the verse, the way a finger would.
      await tester.tap(find.byKey(const ValueKey<String>('lesson-word-3')));
      await settle();
      await tapText(Tr.t('إلى النتيجة'));
      await shot('5-result');

      await tapText(Tr.t('أعد ما أخطأت فيه'));
      await shot('6-repeat');
    });
  }
}
