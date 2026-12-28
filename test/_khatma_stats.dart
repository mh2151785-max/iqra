// The khatma's four stats, measured rather than eyeballed.
//
// The page draws the four-stat row only once a plan exists; an unseeded page
// is the setup form, and a frame of it proves nothing about the row. So this
// harness starts a real plan on a pinned clock, records real pages, and then
// measures each column: its x-range, its centre, and the centres of its label
// and its value, so "centred" and "equal width" are numbers and not a claim.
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
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/widgets.dart' show IqraCard;

import 'support/run_dir.dart';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

Future<void> _ff(String fam, String path) async {
  final Uint8List b = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(fam)
    ..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs', <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _ff('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (HijriCalendar.supportedLocales.contains('ar')) HijriCalendar.setLocal('ar');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 25, 8);
    await Khatma.instance.init();
  });

  for (final String lang in <String>['ar', 'en']) {
  testWidgets('khatma stats $lang', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);

    Settings.instance.language = lang;
    Widget wrap(Widget home) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: Tr.dir,
            child: child ?? const SizedBox.shrink(),
          ),
          home: home,
        );

    // The page box first, the way the app has it after the reader has run once.
    await tester.pumpWidget(wrap(const ReaderPage(page: 1)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(MushafLayout.instance.count, greaterThan(0));

    // A real plan, real pages read, and a clock two days on, so all four
    // values are non-zero and the date is the widest of the four.
    final Khatma k = Khatma.instance;
    k.clock = () => DateTime(2026, 12, 25, 8);
    await k.clear();
    await k.start(fromPage: 1, toPage: 439, days: 30);
    for (int p = 1; p <= 40; p++) {
      await k.recordPage(p);
    }
    k.clock = () => DateTime(2026, 12, 27, 8);
    expect(k.hasPlan, isTrue);
    // ignore: avoid_print
    print('SEED pagesRead=${k.pagesRead} remaining=${k.remainingPages} '
        'daysLeft=${k.daysLeft} target=${k.plan!.targetDate} '
        'todayRequired=${k.todayRequired} todayRead=${k.todayRead} '
        'todayRemaining=${k.todayRemaining}');

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(RepaintBoundary(key: key, child: const KhatmaPage())));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));

    // The row sits below the fold on a 390x844 screen; bring it into the frame
    // instead of photographing the top of the card and calling it the row.
    // The keys are built from the labels, and the labels are language: look
    // the columns up by their prefix so the same harness measures both.
    final Finder rowFinder = find.byWidgetPredicate((Widget w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('khatma-stat-'));
    expect(rowFinder, findsNWidgets(4),
        reason: 'the four-stat row must exist: a plan is seeded');
    await tester.ensureVisible(rowFinder.last);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    // The card the row lives in, so "touches the edge" is a number.
    final Rect card = tester.getRect(
        find.ancestor(of: rowFinder.first, matching: find.byType(IqraCard)).first);
    // ignore: avoid_print
    print('CARD x=${card.left.toStringAsFixed(1)}..${card.right.toStringAsFixed(1)} '
        'w=${card.width.toStringAsFixed(1)}');

    // Two columns share the label «بقي», so the key alone is not a handle:
    // walk every stat column and read its own children's rects.
    final List<Rect> columns = <Rect>[];
    final List<String> names = <String>[];
    for (final Element e in find
        .byWidgetPredicate((Widget w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('khatma-stat-'))
        .evaluate()) {
      final RenderBox box = e.renderObject! as RenderBox;
      // The date is inside a FittedBox, so its painted rect is the transform
      // of its layout rect, not its layout rect: measuring the box alone
      // reports the natural width and hides a value that overflows.
      Rect painted(RenderBox b) => MatrixUtils.transformRect(
          b.getTransformTo(null), Offset.zero & b.size);
      final Rect r = painted(box);
      columns.add(r);
      final String name =
          (e.widget.key! as ValueKey<String>).value.replaceFirst('khatma-stat-', '');
      names.add(name);
      final List<Rect> rs = <Rect>[];
      void walk(Element el) {
        if (el.widget is Text) {
          rs.add(painted(el.renderObject! as RenderBox));
        }
        el.visitChildElements(walk);
      }

      e.visitChildElements(walk);
      // ignore: avoid_print
      print('STAT "$name" x=${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'w=${r.width.toStringAsFixed(1)} centre=${r.center.dx.toStringAsFixed(1)}'
          '${rs.length >= 2 ? ' labelCentre=${rs[0].center.dx.toStringAsFixed(1)}'
              ' valueCentre=${rs[1].center.dx.toStringAsFixed(1)}'
              ' labelToValue=${(rs[1].top - rs[0].bottom).toStringAsFixed(1)}'
              ' valueW=${rs[1].width.toStringAsFixed(1)}' : ' TEXTS=${rs.length}'}');
    }
    columns.sort((Rect a, Rect b) => a.left.compareTo(b.left));
    for (int i = 1; i < columns.length; i++) {
      // ignore: avoid_print
      print('GAP ${i - 1}->$i = '
          '${(columns[i].left - columns[i - 1].right).toStringAsFixed(1)}');
    }

    // What the alternative English date formats would measure, so the choice
    // between four columns and two is a number and not a preference.
    if (lang == 'en') {
      final TextTheme th = Theme.of(tester.element(rowFinder.first)).textTheme;
      for (final String v in <String>['23 January 2027', '23 Jan 2027']) {
        final TextPainter tp = TextPainter(
          text: TextSpan(text: v, style: th.bodyMedium),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(tester.element(rowFinder.first)),
          maxLines: 1,
        )..layout();
        // ignore: avoid_print
        print('WIDTH "$v" = ${tp.width.toStringAsFixed(1)} dp');
        tp.dispose();
      }
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 2);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('khatma-stats-$lang.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
  }
}
