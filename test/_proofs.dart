// Frames and numbers for two fixes: the Latin 8 in the Qibla instruction, and
// the Khatma card's sentence/track clearance and its four stat columns.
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
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/prayer_page.dart' show QiblaPage;

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final RenderRepaintBoundary b =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await b.toImage(pixelRatio: 3);
    final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('IBMPlexSansArabic', <String>[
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
    await Content.instance.init();
    Settings.instance.themeMode = ThemeMode.light;
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
    await Khatma.instance.start(fromPage: 1, toPage: 604, days: 30);
  });

  Widget wrap(Widget home, double scale) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        ),
        home: home,
      );

  testWidgets('qibla: the 8 sits inside the sentence', (WidgetTester tester) async {
    // A compass the platform itself does not trust, which is the state that
    // shows both instructions.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        if (call.method == 'heading') {
          return <String, dynamic>{'azimuth': 100.0, 'accuracy': 1, 'has': true};
        }
        if (call.method == 'hapticsBlocked') return false;
        if (call.method == 'magneticDeclination') return 4.0;
        return true;
      },
    );
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(
      RepaintBoundary(key: key, child: const QiblaPage()),
      1.0,
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 300));

    for (final String text in <String>[
      'حرّك الهاتف على شكل رقم 8 حتى يستقر السهم.',
      'ابعد الهاتف عن المعادن. إن انحرف السهم فحرّكه على شكل رقم 8 لإعادة المعايرة.',
      'حرّك الهاتف على شكل 8 في الهواء حتى تستقر البوصلة. يختفي هذا التنبيه وحده عندما تصحّ القراءة.',
    ]) {
      final Finder f = find.text(text);
      if (f.evaluate().isEmpty) {
        // ignore: avoid_print
        print('QIBLA not on screen: "$text"');
        continue;
      }
      final RenderParagraph rp = tester.renderObject<RenderParagraph>(f.first);
      final int i = text.indexOf('8');
      final List<TextBox> boxes = rp
          .getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
      expect(boxes, isNotEmpty, reason: 'the 8 must be painted');
      final Rect digit = boxes.first.toRect();
      // ignore: avoid_print
      print('QIBLA "${text.substring(0, 22)}..." digit x='
          '${digit.left.toStringAsFixed(1)}..${digit.right.toStringAsFixed(1)} '
          'of line ${rp.size.width.toStringAsFixed(1)}, '
          'mid=${((digit.left + digit.right) / 2).toStringAsFixed(1)}');
    }
    await _shoot(tester, key, 'qibla-fig8-360');
  });

  for (final double width in <double>[360, 320]) {
    testWidgets('khatma at $width dp, largest scale', (WidgetTester tester) async {
      tester.view.physicalSize = Size(width * 3, 780 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(wrap(
        RepaintBoundary(key: key, child: const KhatmaPage()),
        2.0,
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 200));

      // The sentence and the track must not intersect.
      final RenderParagraph sentence =
          tester.renderObject<RenderParagraph>(find.byKey(
              const ValueKey<String>('khatma-sentence')));
      final Finder track = find.byType(LinearProgressIndicator);
      final Rect trackRect = tester.getRect(track.first);
      final Offset sTop = tester.getTopLeft(find.byKey(
          const ValueKey<String>('khatma-sentence')));
      final double sentenceBottom = sTop.dy + sentence.size.height;
      // ignore: avoid_print
      print('KHATMA w=$width sentence bottom=${sentenceBottom.toStringAsFixed(1)} '
          'track top=${trackRect.top.toStringAsFixed(1)} '
          'gap=${(trackRect.top - sentenceBottom).toStringAsFixed(1)}');

      // Four columns: centres and the gaps between them.
      // Two columns are labelled «بقي», so the key is not a unique handle:
      // walk the stat columns in order instead of looking each label up.
      // The finder per column, in reading order: the second and third share
      // the label «بقي», so each is addressed by its own match index.
      final List<String> labels = <String>['قرأت', 'بقي', 'بقي', 'ينتهي'];
      final List<Finder> cells = <Finder>[
        find.byKey(const ValueKey<String>('khatma-stat-قرأت')),
        find.byKey(const ValueKey<String>('khatma-stat-بقي')).at(0),
        find.byKey(const ValueKey<String>('khatma-stat-بقي')).at(1),
        find.byKey(const ValueKey<String>('khatma-stat-ينتهي')),
      ];
      final List<double> centres = <double>[];
      for (int n = 0; n < cells.length; n++) {
        final String l = labels[n];
        final Finder f = cells[n];
        if (f.evaluate().isEmpty) {
          // ignore: avoid_print
          print('KHATMA stat missing: $l');
          continue;
        }
        final Rect r = tester.getRect(f);
        centres.add(r.center.dx);
        // ignore: avoid_print
        print('KHATMA w=$width "$l" x=${r.left.toStringAsFixed(1)}..'
            '${r.right.toStringAsFixed(1)} centre=${r.center.dx.toStringAsFixed(1)} '
            'width=${r.width.toStringAsFixed(1)}');
      }
      for (int i = 1; i < centres.length; i++) {
        // ignore: avoid_print
        print('KHATMA w=$width gap ${i - 1}->$i = '
            '${(centres[i] - centres[i - 1]).abs().toStringAsFixed(1)}');
      }
      await _shoot(tester, key, 'khatma-${width.toInt()}-scale2');
    });
  }
}
