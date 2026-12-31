// Render harness only: the gap between the mode strip and the table it governs,
// measured in dp at three text scales.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/widgets.dart';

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
  });

  testWidgets('gap between the strip and the table, in dp', (WidgetTester tester) async {
    for (final double scale in <double>[1.0, 1.3, 1.4]) {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.dark(),
        builder: (BuildContext c, Widget? w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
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

      final Rect strip =
          tester.getRect(find.byKey(const ValueKey<String>('prayer-bulk-strip')));
      double tableTop = double.infinity;
      for (final Element e in find.byType(IqraCard).evaluate()) {
        final Rect r = tester.getRect(find.byElementPredicate((Element x) => x == e));
        if (r.top > strip.bottom - 1 && r.top < tableTop) tableTop = r.top;
      }
      // ignore: avoid_print
      print('iqra_GAP scale=$scale stripBottom=${strip.bottom.toStringAsFixed(2)} '
          'tableTop=${tableTop.toStringAsFixed(2)} gap=${(tableTop - strip.bottom).toStringAsFixed(2)}');
    }
  });
}
