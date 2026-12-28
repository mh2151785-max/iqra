// The prayer table's names are content and are never cut.
//
// At 360 dp the row printed «الظهر» as «ال…», because the word «• الآن» sat in
// the same line and the name was the flexible one. Same failure as the reciter's
// name in the player bar, so it gets the same test: every character of every
// prayer name is painted, at the widths and text scales people use.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    // 12:30: Dhuhr is the current window, Asr the next one - the row that was
    // truncating is the one on screen.
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
  });

  testWidgets('every prayer name is painted whole', (WidgetTester tester) async {
    for (final double width in <double>[320, 360, 390, 411]) {
      for (final double scale in <double>[1.0, 1.3, 1.6, 2.0]) {
        tester.view.physicalSize = Size(width * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(),
          builder: (BuildContext c, Widget? w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
                textScaler: TextScaler.linear(scale)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: w ?? const SizedBox.shrink(),
            ),
          ),
          home: const Scaffold(body: PrayerPage()),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 200));

        for (final String name in <String>[
          'الفجر',
          'الظهر',
          'العصر',
          'المغرب',
          'العشاء',
        ]) {
          final Finder f = find.text(name);
          if (f.evaluate().isEmpty) continue;
          final RenderParagraph rp = tester.renderObject<RenderParagraph>(f.first);
          final StringBuffer missing = StringBuffer();
          Rect ink = Rect.zero;
          bool first = true;
          for (int i = 0; i < name.length; i++) {
            final List<TextBox> bs = rp.getBoxesForSelection(
                TextSelection(baseOffset: i, extentOffset: i + 1));
            if (bs.isEmpty) {
              missing.write('${name[i]}@$i ');
              continue;
            }
            final Rect r = bs.first.toRect();
            ink = first ? r : ink.expandToInclude(r);
            first = false;
          }
          // ignore: avoid_print
          print('ROW w=$width scale=$scale $name '
              'box=${rp.size.width.toStringAsFixed(1)} '
              'ink=[${ink.left.toStringAsFixed(1)}..${ink.right.toStringAsFixed(1)}] '
              'missing=[$missing]');
          expect(missing, isEmpty,
              reason: 'w=$width scale=$scale: $name lost $missing');
          expect(ink.right, lessThanOrEqualTo(rp.size.width + 0.5),
              reason: 'w=$width scale=$scale: $name is painted outside its box');
        }
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    PrayerService.instance.disposeTicker();
  });
}
