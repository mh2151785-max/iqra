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

Future<void> _f(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  setUpAll(() async {
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _f('UthmanicHafs', <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    final Uint8List b = File('/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync();
    final FontLoader l = FontLoader('MaterialIcons')..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
    await l.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 29, 7, 18);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 29, 7, 18));
    PrayerService.instance.compute();
  });

  testWidgets('time alignment', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
      home: const Scaffold(body: PrayerPage()),
    ));
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    for (final PrayerSlot s in PrayerSlot.values) {
      final Finder f = find.byKey(ValueKey<String>('prayer-time-${s.name}'));
      if (f.evaluate().isEmpty) { print('TIME ${s.name} missing'); continue; }
      final Rect r = tester.getRect(f);
      final Text w = tester.widget<Text>(f);
      final TextPainter tp = TextPainter(
        text: TextSpan(text: w.data, style: w.style),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();
      print('TIME ${s.name} box=${r.left.toStringAsFixed(2)}..${r.right.toStringAsFixed(2)} inkLeft=${(r.right - tp.width).toStringAsFixed(2)} inkW=${tp.width.toStringAsFixed(2)} text=${w.data}');
    }
    final Finder pill = find.byKey(const ValueKey<String>('prayer-state-fajr'));
    if (pill.evaluate().isNotEmpty) {
      await tester.tap(pill.first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
      final Finder items = find.byType(InkWell);
      print('PANEL inkwells=${items.evaluate().length}');
      for (int i = 0; i < items.evaluate().length; i++) {
        final Rect r = tester.getRect(items.at(i));
        if (r.height > 30 && r.height < 60) print('  ITEM h=${r.height.toStringAsFixed(2)} top=${r.top.toStringAsFixed(2)} left=${r.left.toStringAsFixed(2)} w=${r.width.toStringAsFixed(2)}');
      }
    }
  });
}
