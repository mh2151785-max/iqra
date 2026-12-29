// The prayer table's rows: the pill, the divider and the spacing, measured off
// the widget tree and rendered for the eye.
import 'dart:io';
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
import 'package:iqra/data/prayer.dart';
import 'package:iqra/core/settings.dart' show Settings;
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
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer))))
        .load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 29, 21, 53));
    PrayerService.instance.compute();
  });

  testWidgets('prayer rows', (WidgetTester tester) async {
    // Real shadows, not the flat black outlines the test framework draws by
    // default: this render is going to sit beside the shipped frame.
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 0);
    addTearDown(tester.view.reset);
    addTearDown(() => debugDisableShadows = true);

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
        home: const Scaffold(body: PrayerPage()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    for (final PrayerSlot slot in PrayerSlot.values) {
      final Finder row = find.byKey(ValueKey<String>('prayer-row-${slot.key}'));
      if (row.evaluate().isEmpty) {
        // ignore: avoid_print
        print('ROW ${slot.name} missing');
        continue;
      }
      final Rect r = tester.getRect(row);
      // ignore: avoid_print
      print('ROW ${slot.name} y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)} '
          'h ${r.height.toStringAsFixed(1)}');
    }
    for (final Element e in find
        .byWidgetPredicate((Widget w) => w.runtimeType.toString() == '_ModeMenu')
        .evaluate()) {
      final Rect r = tester.getRect(find.byElementPredicate((Element x) => x == e));
      // ignore: avoid_print
      print('PILL y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)} '
          'h ${r.height.toStringAsFixed(1)} x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'w ${r.width.toStringAsFixed(1)}');
    }

    Future<void> shoot(String name) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('/downloads/b29').createSync(recursive: true);
        File('/downloads/b29/prayer_rows_$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    // What colour each pill's edge actually is, per row.
    for (final Element e in find
        .byWidgetPredicate((Widget w) => w.runtimeType.toString() == '_ModeMenu')
        .evaluate()) {
      Color? edge;
      void walk(Element el) {
        el.visitChildren(walk);
        final Widget w = el.widget;
        if (w is Container) {
          final BoxDecoration? d = w.decoration as BoxDecoration?;
          if (d?.border != null && d!.border is Border) {
            edge = (d.border! as Border).top.color;
          }
        }
      }
      walk(e);
      // ignore: avoid_print
      print('EDGE ${e.widget.runtimeType} $edge');
    }
    await shoot('closed');

    // The open state: tap the first pill and capture the panel it opens.
    final Finder pills = find.byWidgetPredicate(
        (Widget w) => w.runtimeType.toString() == '_ModeMenu');
    await tester.tap(pills.at(1), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final Finder panel = find.byWidgetPredicate(
        (Widget w) => w.runtimeType.toString() == '_ModePanel');
    // ignore: avoid_print
    print('PANEL ${panel.evaluate().length}');
    if (panel.evaluate().isNotEmpty) {
      final Rect r = tester.getRect(panel.first);
      // ignore: avoid_print
      print('PANEL rect x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}');
    }
    for (final PrayerSlot slot in PrayerSlot.values) {
      final Finder row = find.byKey(ValueKey<String>('prayer-row-${slot.key}'));
      if (row.evaluate().isEmpty) continue;
      final Rect r = tester.getRect(row);
      // ignore: avoid_print
      print('ROW-OPEN ${slot.name} y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}');
    }
    await shoot('open');
  });
}
