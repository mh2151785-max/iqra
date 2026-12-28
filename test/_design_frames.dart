// Design options as frames: the Quran tab's card, the prayer card's countdown,
// and the misbaha. Nothing here is wired into the app - each treatment is drawn
// so a choice can be made before any of them is built. Everything is drawn on
// the app's real dark surfaces, because that is the only way he has seen it.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames, surahNameFor;
import 'package:iqra/ui/widgets.dart';

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  List<Ayah> pageAyahs = const <Ayah>[];
  String surahName = '';
  const Color paperColor = Color(0xFFFBF8F0);
  const Color paperEdge = Color(0xFFE4DCC8);

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader mi = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
    await mi.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 23, 21);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 23, 21));
    PrayerService.instance.compute();
    pageAyahs = await Content.instance.ayahsOfPage(599);
    surahName = pageAyahs.isEmpty ? '' : surahNameFor(pageAyahs.first.surah);
  });

  String remaining() => fmtRemaining(PrayerService.instance.remaining());
  String nextClock() => fmtTime(PrayerService.instance.next().at,
      latin: Settings.instance.latinDigits);

  String preview() => pageAyahs.isEmpty
      ? ''
      : pageAyahs
          .take(2)
          .map((Ayah x) => x.text)
          .join(' ')
          .replaceAll(RegExp('[\u0660-\u0669\u06DD\u06E9]'), '')
          .trim();

  Future<void> frame(
    WidgetTester tester,
    String name,
    Widget Function(BuildContext) build,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    final ThemeData theme = IqraTheme.dark();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (BuildContext c, Widget? w) => RepaintBoundary(
        key: key,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(
            padding: const EdgeInsets.only(top: 24),
            viewPadding: const EdgeInsets.only(top: 24),
            textScaler: TextScaler.noScaling,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Builder(
            builder: (BuildContext c) => ListView(
              padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
              children: <Widget>[const SizedBox(height: 14), build(c)],
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  // ------------------------------------------------------- quran tab card

  Widget sheet({required double height, required Widget child}) => Container(
        height: height,
        decoration: BoxDecoration(
          color: paperColor,
          borderRadius: BorderRadius.circular(IqraRadius.rLg),
          border: Border.all(color: paperEdge),
        ),
        child: child,
      );

  Widget pageMark(int page, Color ink, Color edge) => Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: edge, width: 1.4),
        ),
        child: Text(
          Settings.instance.n(page),
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 15,
            color: ink,
          ),
        ),
      );

  Widget previewText({double size = 19, int lines = 2}) => Text(
        preview(),
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'UthmanicHafs',
          fontSize: size,
          height: 2.0,
          color: const Color(0xFF1B1B1F),
        ),
      );

  testWidgets('quran A', (WidgetTester tester) async {
    await frame(tester, 'design-quran-a', (BuildContext c) {
      final TextTheme t = Theme.of(c).textTheme;
      return IqraCard(
        onTap: () {},
        child: Row(
          children: <Widget>[
            pageMark(599, const Color(0xFF6B5B45), const Color(0xFFB08A3E)),
            const SizedBox(width: IqraSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('المصحف', style: t.titleLarge),
                  const SizedBox(height: 2),
                  Text('صفحة ٥٩٩ · الكهف', style: t.bodySmall),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: sheet(
                height: 86,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: previewText(size: 13),
                ),
              ),
            ),
          ],
        ),
      );
    });
  });

  testWidgets('quran B', (WidgetTester tester) async {
    await frame(tester, 'design-quran-b', (BuildContext c) {
      return sheet(
        height: 190,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(surahName,
                      style: const TextStyle(
                          fontFamily: 'IBMPlexSansArabic',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B5B45))),
                  const Spacer(),
                  const Text('المصحف',
                      style: TextStyle(
                          fontFamily: 'IBMPlexSansArabic',
                          fontSize: 12,
                          color: Color(0xFF9A8A72))),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(child: previewText(size: 17)),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  pageMark(599, const Color(0xFF6B5B45), const Color(0xFFB08A3E)),
                  const SizedBox(width: 10),
                  const Text('تابع من صفحة ٥٩٩',
                      style: TextStyle(
                          fontFamily: 'IBMPlexSansArabic',
                          fontSize: 13,
                          color: Color(0xFF3A3128))),
                  const Spacer(),
                  const Icon(Icons.chevron_left,
                      size: 20, color: Color(0xFF3A3128)),
                ],
              ),
            ],
          ),
        ),
      );
    });
  });

  testWidgets('quran C', (WidgetTester tester) async {
    await frame(tester, 'design-quran-c', (BuildContext c) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(IqraRadius.rLg),
            ),
          ),
          onPressed: () {},
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const <Widget>[
              Icon(Icons.menu_book_outlined, size: 20),
              SizedBox(width: 10),
              Text('تابع من صفحة ٥٩٩',
                  style:
                      TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 16)),
            ],
          ),
        ),
      );
    });
  });

  // ------------------------------------------------------------ countdown

  Widget heroCard(BuildContext c, Widget child, {double height = 150}) {
    final IqraPalette p = c.midad;
    return Container(
      height: height,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.heroFill,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
      ),
      child: child,
    );
  }

  TextStyle inkOf(BuildContext c, {double size = 15, FontWeight? w}) => TextStyle(
      fontFamily: 'IBMPlexSansArabic',
      fontSize: size,
      fontWeight: w,
      color: c.midad.heroInk);
  TextStyle mutedOf(BuildContext c, {double size = 12}) => TextStyle(
      fontFamily: 'IBMPlexSansArabic',
      fontSize: size,
      color: c.midad.heroMuted);

  testWidgets('count A', (WidgetTester tester) async {
    await frame(tester, 'design-countdown-a', (BuildContext c) {
      final IqraPalette p = c.midad;
      return heroCard(
        c,
        Row(
          children: <Widget>[
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      value: PrayerService.instance.progress(),
                      strokeWidth: 6,
                      backgroundColor: p.heroTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(p.heroProgress),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(remaining(),
                            style: inkOf(c, size: 15).copyWith(height: 1.1)),
                        Text('متبقية',
                            style: mutedOf(c, size: 8.5).copyWith(height: 1.2)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('فجر الغد', style: inkOf(c)),
                Text('الفجر', style: inkOf(c, size: 40, w: FontWeight.w700)),
                Text(nextClock(), style: inkOf(c)),
              ],
            ),
          ],
        ),
      );
    });
  });

  testWidgets('count B', (WidgetTester tester) async {
    await frame(tester, 'design-countdown-b', (BuildContext c) {
      final IqraPalette p = c.midad;
      return heroCard(
        c,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('فجر الغد · ${nextClock()}', style: inkOf(c)),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(remaining(), style: inkOf(c, size: 40, w: FontWeight.w700)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, right: 8),
                  child: Text('باقي على الأذان', style: inkOf(c)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: PrayerService.instance.progress(),
                minHeight: 5,
                backgroundColor: p.heroTrack,
                valueColor: AlwaysStoppedAnimation<Color>(p.heroProgress),
              ),
            ),
          ],
        ),
      );
    });
  });

  testWidgets('count C', (WidgetTester tester) async {
    await frame(tester, 'design-countdown-c', (BuildContext c) {
      final IqraPalette p = c.midad;
      return heroCard(
        c,
        Row(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('الصلاة القادمة', style: inkOf(c)),
                Text('فجر الغد', style: inkOf(c, size: 34, w: FontWeight.w700)),
                Text(nextClock(), style: inkOf(c)),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: p.accentContainer,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: p.accent),
              ),
              child: Text(
                'باقي ${remaining()}',
                style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 14,
                    color: p.onAccentContainer),
              ),
            ),
          ],
        ),
      );
    });
  });

  testWidgets('count D', (WidgetTester tester) async {
    await frame(tester, 'design-countdown-d', (BuildContext c) {
      return heroCard(
        c,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text('فجر الغد', style: inkOf(c)),
                const Spacer(),
                Text(nextClock(), style: inkOf(c)),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(remaining(), style: inkOf(c, size: 30, w: FontWeight.w700)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6, right: 8),
                  child: Text('متبقية', style: inkOf(c)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('باقي على أذان الفجر', style: mutedOf(c)),
          ],
        ),
      );
    });
  });

  // --------------------------------------------------------------- misbaha

  testWidgets('tasbih A', (WidgetTester tester) async {
    await frame(tester, 'design-tasbih-a', (BuildContext c) {
      final IqraPalette p = c.midad;
      final TextTheme t = Theme.of(c).textTheme;
      return IqraCard(
        child: SizedBox(
          height: 300,
          child: Center(
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  for (int i = 0; i < 33; i++)
                    Transform.translate(
                      offset: Offset(
                        108 * math.cos((i / 33) * 2 * math.pi - math.pi / 2),
                        108 * math.sin((i / 33) * 2 * math.pi - math.pi / 2),
                      ),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i <= 12 ? p.accent : p.accent.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('١٣',
                          style: t.headlineMedium?.copyWith(color: p.ink)),
                      Text('من ٣٣', style: t.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  });

  testWidgets('tasbih B', (WidgetTester tester) async {
    await frame(tester, 'design-tasbih-b', (BuildContext c) {
      final IqraPalette p = c.midad;
      final TextTheme t = Theme.of(c).textTheme;
      return IqraCard(
        child: SizedBox(
          height: 300,
          child: Center(
            child: SizedBox(
              width: 210,
              height: 210,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      value: 13 / 33,
                      strokeWidth: 10,
                      backgroundColor: p.heroTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('١٣',
                          style: t.displaySmall?.copyWith(color: p.ink)),
                      Text('اضغط للتسبيح', style: t.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  });

  testWidgets('tasbih C', (WidgetTester tester) async {
    await frame(tester, 'design-tasbih-c', (BuildContext c) {
      final IqraPalette p = c.midad;
      final TextTheme t = Theme.of(c).textTheme;
      return IqraCard(
        child: SizedBox(
          height: 300,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text('سبحان الله', style: t.titleMedium),
              const SizedBox(height: 18),
              Text('١٣', style: t.displaySmall?.copyWith(color: p.ink)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  FilledButton(onPressed: () {}, child: const Text('سبّح')),
                  const SizedBox(width: 12),
                  OutlinedButton(onPressed: () {}, child: const Text('صفّر')),
                ],
              ),
            ],
          ),
        ),
      );
    });
  });
}
