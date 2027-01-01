// The memorisation flow, photographed step by step, in Arabic, as he would see
// it: the list, the new-range dialog empty and filled, then the lesson.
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
import 'package:iqra/data/hifz_lesson.dart';
import 'package:iqra/ui/hifz_lesson_page.dart';
import 'package:iqra/ui/hifz_page.dart';
import 'package:iqra/ui/widgets.dart' show IqraCard;
import 'package:iqra/ui/prayer_page.dart' show QiblaPage;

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
    await Settings.instance.setLanguage('ar');
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2027, 1, 1, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
    await h.add(surah: 67, fromAyah: 1, toAyah: 8, surahAyahCount: 30);
    final HifzItem held =
        await h.add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);
    await h.markMemorised(held.id);
    await HifzSittings.instance.clearAll();
  });

  for (final String lang in <String>['ar', 'en']) {
  testWidgets('the walk $lang', (WidgetTester tester) async {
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
        final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
        final String path = '/downloads/w49-$name-$lang.png';
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('SHOT $path');
      });
    }

    Future<void> pumpScreen(Widget home) async {
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: Tr.dir,
            child: w ?? const SizedBox.shrink(),
          ),
          home: home,
        ),
      ));
      for (int i = 0; i < 3; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> settle() async {
      for (int i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    // 1. the list
    await pumpScreen(const HifzPage());
    await shot('1-list');

    // 2. the card opened
    await tester.tap(find.byType(IqraCard).first);
    await settle();
    await shot('2-card-open');

    // 3. the new-range dialog, empty
    final List<Surah> surahs =
        (await tester.runAsync<List<Surah>>(() => Content.instance.surahs()))!;
    await pumpScreen(Scaffold(
      body: HifzEditorDialog(surahs: surahs, initialSurah: surahs[66]),
    ));
    await shot('3-dialog');

    // 4. the lesson, screen by screen
    await pumpScreen(HifzLessonPage(
      surah: 67,
      fromAyah: 1,
      toAyah: 8,
      title: 'الملك · الآيات ١–٨',
      today: DateTime(2027, 1, 1),
    ));
    await shot('4-lesson-day');
    await tester.tap(find.text(Tr.t('ابدأ الدرس الجديد')));
    await settle();
    await shot('5-listen');
    await tester.tap(find.text(Tr.t('انتهيت من التكرار')));
    await settle();
    await shot('6-recall');
    await tester.tap(find.text(Tr.t('أظهر الآية')));
    await settle();
    await tester.tap(find.text(Tr.t('اختبر نفسك')));
    await settle();
    await shot('7-test');
    await tester.tap(find.text(Tr.t('أكملت الآية')));
    await settle();
    await tester.tap(find.byKey(const ValueKey<String>('lesson-word-3')));
    await settle();
    await tester.tap(find.text(Tr.t('إلى النتيجة')));
    await settle();
    await shot('8-result');
    await tester.tap(find.text(Tr.t('أعد ما أخطأت فيه')));
    await settle();
    await shot('9-repeat');
    if (lang == 'en') {
      try {
        await pumpScreen(const QiblaPage());
        await shot('qibla');
      } catch (e) {
        // ignore: avoid_print
        print('QIBLA FAILED $e');
      }
    }
  });
  }
}
