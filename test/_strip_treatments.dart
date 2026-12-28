// Three treatments for the Quran hub card's header strip («المصحف» through the
// surah name), each drawn at rest, so the owner can pick one before anything is
// wired into the shipping card. The card here is a reproduction of the real
// one built from the same tokens and the same metrics; the live card is
// untouched.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/direction.dart';
import 'package:iqra/ui/widgets.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

enum Treatment { none, rule, band, stub }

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
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  Future<void> settle(WidgetTester tester, [int ms = 600]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Widget card(String surah, String preview, int page, Treatment tr) {
    return _StripCard(
        surah: surah, preview: preview, page: page, treatment: tr);
  }

  for (final Treatment tr in Treatment.values) {
    testWidgets('strip ${tr.name}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 260 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final List<Ayah> ayahs =
          (await tester.runAsync(() => Content.instance.ayahsOfPage(598)))!;
      final List<Surah> surahs =
          (await tester.runAsync(() => Content.instance.surahs()))!;
      final Surah head = surahs.firstWhere(
          (Surah x) => x.number == ayahs.first.surah,
          orElse: () => surahs.first);
      final String surah = head.nameTashkeel ?? head.name;
      final String preview = ayahs.isEmpty
          ? ''
          : ayahs
              .take(2)
              .map((Ayah a) => a.text)
              .join(' ')
              .replaceAll(RegExp('[\u0660-\u0669\u06DD\u06E9]'), '')
              .trim();

      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            backgroundColor: IqraPageTone.paper.page,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(IqraSpace.s5),
                child: card(surah, preview, 598, tr),
              ),
            ),
          ),
        ),
      ));
      // The treatment plays once on entry; the frame is taken at rest, after it
      // has finished, which is the state the card would sit in all day.
      await settle(tester, 900);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester, 200);
      await shoot(tester, key, '/downloads/strip-${tr.name}.png');
    });
  }
}

class _StripCard extends StatelessWidget {
  const _StripCard({
    required this.surah,
    required this.preview,
    required this.page,
    required this.treatment,
  });

  final String surah;
  final String preview;
  final int page;
  final Treatment treatment;

  @override
  Widget build(BuildContext context) {
    final IqraPageTone tone = context.pageTone;
    final TextTheme t = Theme.of(context).textTheme;
    final Settings s = Settings.instance;
    return IqraCard(
      color: tone.page,
      padding: const EdgeInsets.fromLTRB(
        IqraSpace.s5,
        IqraSpace.s4,
        IqraSpace.s5,
        IqraSpace.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Stack(
            children: <Widget>[
              // The band, when the treatment is a tint rather than a rule.
              if (treatment == Treatment.band)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: tone.marker.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  IqraSpace.s2,
                  IqraSpace.s2,
                  IqraSpace.s2,
                  IqraSpace.s2,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        surah,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: IqraFonts.mushaf,
                          fontSize: 17,
                          height: 1.4,
                          color: tone.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: IqraSpace.s3),
                    Text(
                      Tr.t('المصحف'),
                      style: t.labelLarge?.copyWith(
                        color: tone.marker,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // The rule the strip draws, at rest: full width for the restrained
          // one, the first 40% from the start edge for the stub.
          if (treatment == Treatment.rule)
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s2),
              child: Container(height: 1.5, color: tone.marker),
            ),
          if (treatment == Treatment.stub)
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s2),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: 0.4,
                  child: Container(height: 1.5, color: tone.marker),
                ),
              ),
            ),
          const SizedBox(height: IqraSpace.s3),
          Text(
            preview,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
            maxLines: 2,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: 19,
              height: 1.9,
              color: tone.ink,
            ),
          ),
          const SizedBox(height: IqraSpace.s4),
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tone.marker, width: 1.4),
                ),
                child: Text(
                  s.n(page),
                  style: t.labelLarge?.copyWith(
                    color: tone.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: IqraSpace.s3),
              Expanded(
                child: Text(
                  Tr.t('تابع من صفحة {p1}', <String, String>{'p1': s.n(page)}),
                  style: t.bodyMedium?.copyWith(color: tone.ink),
                ),
              ),
              chevronForward(context, size: 20, color: tone.marker),
            ],
          ),
        ],
      ),
    );
  }
}
