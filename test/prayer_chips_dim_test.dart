// An ended row is grey throughout, the chips included.
//
// The name, the time and the state word greyed while the three chips kept the
// bright fill, so an ended row still looked live at the one place a person
// touches. The selected chip keeps a visible selected treatment in the greyed
// palette: the row is over, not unreadable.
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

import 'package:iqra/core/format.dart';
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
  });

  testWidgets('ended rows grey their chips, the live row does not',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: RepaintBoundary(key: key, child: const Scaffold(body: PrayerPage())),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));

    /// The edge of the row's control. It used to be three filled chips and the
    /// dimming was read off the fill; the row now carries one outlined pill, so
    /// the same question - does an ended row dim the thing a person touches -
    /// is asked of the pill's border, which is the part that carries the
    /// control's weight. Its ink dims with it.
    Color? pillEdge(String rowKey) {
      final Finder row = find.byKey(ValueKey<String>('prayer-row-$rowKey'));
      final Iterable<Container> containers = tester
          .widgetList<Container>(find.descendant(
              of: row, matching: find.byType(Container)))
          .where((Container c) {
        final BoxDecoration? d = c.decoration as BoxDecoration?;
        return d?.borderRadius != null && d?.border != null;
      });
      for (final Container c in containers) {
        final BoxDecoration d = c.decoration! as BoxDecoration;
        final Border b = d.border! as Border;
        if (b.top.color.a > 0) return b.top.color;
      }
      return null;
    }

    // ignore: avoid_print
    print('RING now=${PrayerService.instance.now} '
        'next=${PrayerService.instance.next().at} '
        'remaining=${PrayerService.instance.remaining()} '
        'formatted="${fmtRemaining(PrayerService.instance.remaining())}"');
    final Color? ended = pillEdge('fajr');
    final Color? live = pillEdge('dhuhr');
    // ignore: avoid_print
    print('CHIPS endedRowEdge=${ended?.toARGB32().toRadixString(16)} '
        'liveRowEdge=${live?.toARGB32().toRadixString(16)} '
        'alphaEnded=${ended?.a.toStringAsFixed(2)} '
        'alphaLive=${live?.a.toStringAsFixed(2)}');
    expect(ended, isNotNull);
    expect(live, isNotNull);
    expect(ended!.a, lessThan(live!.a),
        reason: 'the ended row\'s control must be dimmed against the live '
            'row\'s');

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chips-ended-vs-live.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
    PrayerService.instance.disposeTicker();
  });
}
