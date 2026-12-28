// The four states of the home prayer strip, in one frame, at one width.
//
// The owner asked for frames of all three colours on 27 December and said one
// frame carrying all of them is better than three. Each row is the strip at a
// held clock, with the clock and what it is showing written above it, so the
// picture can be read without the code.
//
// Run: flutter test test/_strip_states.dart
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
import 'package:iqra/ui/widgets.dart';
import 'support/run_dir.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.latinDigits = false;
    Settings.instance.language = 'ar';
  });

  final Map<String, DateTime> times = <String, DateTime>{
    'fajr': DateTime(2026, 12, 25, 5, 16),
    'dhuhr': DateTime(2026, 12, 25, 11, 56),
    'asr': DateTime(2026, 12, 25, 14, 43),
    'maghrib': DateTime(2026, 12, 25, 17, 2),
    'isha': DateTime(2026, 12, 25, 18, 25),
  };

  testWidgets('strip states', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 660 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Widget row(String caption, DateTime now, String next, DateTime? nextAt) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(
                start: 16, end: 16, top: 14, bottom: 6),
            child: Text(
              caption,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
            child: PrayerStrip(
                times: times, next: next, nextAt: nextAt, now: now),
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0x11000000)),
        ],
      );
    }

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                row('٩:٠٠ م · القادمة: الفجر غدًا ٥:١٦ ص',
                    DateTime(2026, 12, 25, 21), 'fajr',
                    DateTime(2026, 12, 26, 5, 16)),
                row('٦:٠٥ م · العشاء بعد ٢٠ دقيقة وهي القادمة',
                    DateTime(2026, 12, 25, 18, 5), 'isha', null),
                row('١:٣٠ م · القادمة: العصر بعد ٧٣ دقيقة',
                    DateTime(2026, 12, 25, 13, 30), 'asr', null),
                row('٣:٣٠ م · العصر سابقه ٤٧ دقيقة، القادمة: المغرب',
                    DateTime(2026, 12, 25, 15, 30), 'maghrib', null),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 80));

    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d == null || !d.contains(':')) continue;
      final Color? c = t.style?.color;
      // ignore: avoid_print
      print('STRIP "$d" ${c == null ? 'null' : c.toARGB32().toRadixString(16)}');
    }

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('strip-states.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
