// The 1.3.51 screens, photographed from the real widgets: the day screen with
// the sound switch, the typed test empty, mid-way and on a miss, the result,
// and the repeat with its decoy.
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
import 'package:iqra/data/hifz.dart';
import 'package:iqra/data/hifz_grade.dart';
import 'package:iqra/data/hifz_lesson.dart';
import 'package:iqra/ui/hifz_lesson_page.dart';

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
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2027, 1, 1, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
    await h.add(surah: 67, fromAyah: 1, toAyah: 8, surahAyahCount: 30);
    await HifzSittings.instance.clearAll();
  });

  for (final String lang in <String>['ar', 'en']) {
    testWidgets('the 1.3.51 screens $lang', (WidgetTester tester) async {
      await Settings.instance.setLanguage(lang);
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 12 * 3);
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();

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
          final String path = '/downloads/h51-$name-$lang.png';
          File(path).writeAsBytesSync(png!.buffer.asUint8List());
          // ignore: avoid_print
          print('SHOT $path');
        });
      }

      Future<void> settle() async {
        for (int i = 0; i < 6; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 120)));
          await tester.pump(const Duration(milliseconds: 60));
        }
      }

      Future<void> tapText(String label) async {
        await tester.tap(find.text(label).last);
        await settle();
      }

      Future<void> typeWord(String w) async {
        await tester.enterText(find.byType(TextField), w);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle();
      }

      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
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
      await settle();

      // 1. the day screen, with the sound switch at the top
      await shot('1-day');

      await tapText(Tr.t('ابدأ الدرس الجديد'));
      await tapText(Tr.t('انتهيت من التكرار'));
      await tapText(Tr.t('أظهر الآية'));
      await tapText(Tr.t('اختبر نفسك'));
      // 2. the test, empty: the ayah hidden, its first two words the hint
      await shot('2-test-empty');

      final Ayah ayah = (await tester.runAsync<Ayah?>(
          () => Content.instance.ayahAt(67, 1)))!;
      final List<String> words = lessonWords(ayah.text);
      final List<String> plain = <String>[
        for (final String w in words) stripDiacritics(w),
      ];

      // 3. mid-way: the opening is given, then two words locked exactly, one
      //    locked as the keyboard writes it, and the next word half typed
      await typeWord(words[2]);
      await typeWord(words[3]);
      await typeWord(plain[4]);
      await tester.enterText(find.byType(TextField), plain[5].substring(0, 2));
      await settle();
      await shot('3-test-mid');

      // 4. a miss: the slot keeps the word he wrote and asks once more
      await typeWord('كذا');
      await shot('4-test-wrong');

      // the second try misses as well, so the word is revealed and marked
      await typeWord('كذا');
      for (int i = 6; i < words.length; i++) {
        await typeWord(words[i]);
      }
      await tapText(Tr.t('إلى النتيجة'));
      // 5. the result: the percentage, the three counts, the differences
      await shot('5-result');

      // 6. the repeat: his missed word, and a decoy from the next ayah
      await tapText(Tr.t('أعد ما أخطأت فيه'));
      await shot('6-repeat');
    });
  }
}
