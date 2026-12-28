// One table, one size per thing.
//
// He saw Dhuhr's time as larger than the others. The rule is that every time in
// the strip is set at exactly the same size, and the same for the state word and
// the name: only colour may differ between the current row and the rest. This
// measures the painted box of each one in all six rows at every width and scale
// we cover, so a size that drifts is caught here and not by his eye.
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

const List<String> _slots = <String>[
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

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
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
  });

  testWidgets('every time, state word and name is one size', (WidgetTester tester) async {
    for (final double width in <double>[320, 360, 390, 411]) {
      for (final double scale in <double>[1.0, 1.3, 1.6, 2.0]) {
        tester.view.physicalSize = Size(width * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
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
          home: const Scaffold(body: PrayerPage()),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 200));

        /// The painted box and the declared size of one keyed text.
        ({double h, double size, FontWeight? w}) measure(String prefix, String slot) {
          final Finder f = find.byKey(ValueKey<String>('$prefix-$slot'));
          final RenderParagraph rp = tester.renderObject<RenderParagraph>(f);
          final TextStyle st = rp.text.style ?? const TextStyle();
          return (h: rp.size.height, size: st.fontSize ?? 0, w: st.fontWeight);
        }

        for (final String prefix in <String>['prayer-time', 'prayer-state', 'prayer-name']) {
          final List<({double h, double size, FontWeight? w})> all =
              <({double h, double size, FontWeight? w})>[
            for (final String s in _slots) measure(prefix, s),
          ];
          final StringBuffer report = StringBuffer();
          for (int i = 0; i < _slots.length; i++) {
            report.write('${_slots[i]}=${all[i].size.toStringAsFixed(2)}sp/'
                '${all[i].h.toStringAsFixed(2)}dp/${all[i].w?.value} ');
          }
          // ignore: avoid_print
          print('UNIFORM w=$width scale=$scale $prefix $report');
          final double size0 = all.first.size;
          final double h0 = all.first.h;
          for (int i = 1; i < all.length; i++) {
            expect(all[i].size, size0,
                reason: 'w=$width scale=$scale: ${_slots[i]} $prefix is '
                    '${all[i].size}sp, ${_slots.first} is ${size0}sp');
            expect((all[i].h - h0).abs(), lessThan(0.6),
                reason: 'w=$width scale=$scale: ${_slots[i]} $prefix is '
                    '${all[i].h}dp tall, ${_slots.first} is ${h0}dp');
            // Weight is no longer uniform, and that is the owner's rule of
            // 27 December: the prayer whose turn it is, and the one inside its
            // hour, are heavy as well as coloured - «عريضة + أزرق مع بعض».
            // Size and height stay one for every row; only the mark differs.
            expect(all[i].w == all.first.w || all[i].w == FontWeight.w600,
                isTrue,
                reason: 'w=$width scale=$scale: ${_slots[i]} $prefix has '
                    'weight ${all[i].w}, which is neither the row weight nor '
                    'the mark weight');
          }
        }
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    PrayerService.instance.disposeTicker();
  });

  testWidgets('the sunrise note is whole before sunrise too', (WidgetTester tester) async {
    // 03:30: sunrise is still ahead, so the row says what is going to end
    // rather than what has ended - the other of the two strings.
    PrayerService.clock = () => DateTime(2026, 12, 26, 3, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 3, 30));
    PrayerService.instance.compute();
    for (final double width in <double>[320, 360, 390, 411]) {
      for (final double scale in <double>[1.0, 1.3, 1.6, 2.0]) {
        tester.view.physicalSize = Size(width * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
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
          home: const Scaffold(body: PrayerPage()),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 200));
        const String text = 'ينتهي وقت الفجر';
        final Finder f = find.text(text);
        expect(f, findsOneWidget, reason: 'w=$width scale=$scale: the sunrise '
            'row does not say what is going to end');
        final RenderParagraph rp = tester.renderObject<RenderParagraph>(f);
        final StringBuffer missing = StringBuffer();
        double inkRight = 0;
        for (int i = 0; i < text.length; i++) {
          final List<TextBox> bs = rp.getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1));
          if (bs.isEmpty) {
            missing.write('${text[i]}@$i ');
            continue;
          }
          if (bs.first.toRect().right > inkRight) inkRight = bs.first.toRect().right;
        }
        // ignore: avoid_print
        print('SUNRISE-AHEAD w=$width scale=$scale box='
            '${rp.size.width.toStringAsFixed(1)} missing=[$missing]');
        expect(missing, isEmpty, reason: 'w=$width scale=$scale: $missing');
        expect(inkRight, lessThanOrEqualTo(rp.size.width + 0.5));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    PrayerService.instance.disposeTicker();
  });

  testWidgets('the sunrise note is whole before sunrise too', (WidgetTester tester) async {
    PrayerService.clock = () => DateTime(2026, 12, 26, 3, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 3, 30));
    PrayerService.instance.compute();
    for (final double width in <double>[320, 360, 390, 411]) {
      for (final double scale in <double>[1.0, 1.3, 1.6, 2.0]) {
        tester.view.physicalSize = Size(width * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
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
          home: const Scaffold(body: PrayerPage()),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 200));
        const String text = 'ينتهي وقت الفجر';
        final Finder f = find.text(text);
        expect(f, findsOneWidget,
            reason: 'w=$width scale=$scale: the sunrise row does not say what '
                'is going to end');
        final RenderParagraph rp = tester.renderObject<RenderParagraph>(f);
        final StringBuffer missing = StringBuffer();
        double inkRight = 0;
        for (int i = 0; i < text.length; i++) {
          final List<TextBox> bs = rp.getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1));
          if (bs.isEmpty) {
            missing.write('${text[i]}@$i ');
            continue;
          }
          if (bs.first.toRect().right > inkRight) inkRight = bs.first.toRect().right;
        }
        // ignore: avoid_print
        print('SUNRISE-AHEAD w=$width scale=$scale box='
            '${rp.size.width.toStringAsFixed(1)} missing=[$missing]');
        expect(missing, isEmpty, reason: 'w=$width scale=$scale: $missing');
        expect(inkRight, lessThanOrEqualTo(rp.size.width + 0.5));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    PrayerService.instance.disposeTicker();
  });
}
