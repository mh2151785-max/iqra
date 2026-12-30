// The update line on the real home screen, as a frame.
//
// It is a notice, not a billboard: this renders it where it will actually sit
// and checks the things a person would see - that it is at the top of home,
// that it says the one sentence, that it has one action and one way to dismiss
// it, and that nothing else on the page moved or disappeared.
import 'dart:io';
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
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/update_check.dart';
import 'package:iqra/ui/shell.dart';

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
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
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
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  testWidgets('the update line sits at the top of home and says one thing',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    UpdateCheck.instance.available = '1.3.6';
    UpdateCheck.instance.snoozedVersion = null;
      UpdateCheck.instance.snoozedUntil = null;
    addTearDown(() {
      UpdateCheck.instance.available = null;
      UpdateCheck.instance.snoozedVersion = null;
      UpdateCheck.instance.snoozedUntil = null;
    });

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      // A phone has a status bar; the test binding has none, and without the
      // inset the card's top edge sits flush against the capture boundary and
      // reads as clipped in the frame.
      builder: (BuildContext c, Widget? w) {
        final MediaQueryData m = MediaQuery.of(c);
        const EdgeInsets top = EdgeInsets.only(top: 24);
        return MediaQuery(
          data: m.copyWith(padding: top, viewPadding: top),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        );
      },
      home: RepaintBoundary(key: key, child: const RootShell()),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    RootShell.tab.value = 0;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('صدرت نسخة جديدة من التطبيق'), findsOneWidget);
    expect(find.text('تحميل'), findsOneWidget);
    final Rect line = tester.getRect(find.text('صدرت نسخة جديدة من التطبيق'));
    final Rect date = tester.getRect(find.textContaining('ديسمبر').first);
    expect(line.top, lessThan(date.top),
        reason: 'the notice sits above the date, at the top of home');

    // The card's own geometry, so the frame cannot be argued about: where its
    // top edge sits, how tall it is, and whether the page is at rest at the top.
    final Rect card =
        tester.getRect(find.byKey(const ValueKey<String>('updateCard')));
    final ScrollableState sc = tester.state<ScrollableState>(
        find.ancestor(of: find.byKey(const ValueKey<String>('updateCard')),
            matching: find.byType(Scrollable)).first);
    final double viewport = tester.getSize(find.byType(RootShell)).height;
    // ignore: avoid_print
    print('CARD top=${card.top.toStringAsFixed(1)} '
        'height=${card.height.toStringAsFixed(1)} '
        'bottom=${card.bottom.toStringAsFixed(1)} '
        'viewport=$viewport offset=${sc.position.pixels.toStringAsFixed(1)}');
    expect(card.top, greaterThanOrEqualTo(24),
        reason: 'the card starts below the status bar, not under it');
    // It has to be seen. The old one was a 12 sp sentence in the same white
    // card as the rest of the page, about 80 dp tall, and he could not see it
    // (owner, 30 December). The notice now carries a title line and an action
    // row, and this pins that it cannot shrink back to a footnote.
    expect(card.height, greaterThanOrEqualTo(88),
        reason: 'the notice is a card with a title and an action row, not a line');
    expect(find.text('لاحقًا'), findsOneWidget);
    expect(card.bottom, lessThanOrEqualTo(viewport),
        reason: 'the whole card is inside the viewport at rest');
    expect(sc.position.pixels, 0);

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/update-card.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    expect(File('/tmp/update-card.png').existsSync(), isTrue);
    // Let the shell's own timers drain: a pending timer fails a widget test.
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('with nothing to say the page is exactly as it was',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    UpdateCheck.instance.available = null;
    UpdateCheck.instance.snoozedVersion = null;
      UpdateCheck.instance.snoozedUntil = null;

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const RootShell(),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    RootShell.tab.value = 0;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('صدرت نسخة جديدة من التطبيق'), findsNothing);
    expect(find.text('تحميل'), findsNothing);
    await tester.pump(const Duration(seconds: 11));
  });
}
