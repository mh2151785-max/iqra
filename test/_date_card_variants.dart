// Design renders only. Nothing here is in lib/, so nothing here can reach a
// release: these are the three candidate headers for the home date card and,
// for the strongest, the two calendars they open.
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

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/hijri_date.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

final DateTime kToday = DateTime(2026, 12, 25);
final HijriDate kHijri = HijriService.instance.dateOf(kToday);

Color get _lavender => IqraLightColors.accentContainer;

Widget _card(BuildContext context, {required Widget child, VoidCallback? onTap}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  final Color bg = cs.primaryContainer;
  final Color edge = Color.alphaBlend(cs.primary.withValues(alpha: 0.30), bg);
  return Material(
    color: bg,
    borderRadius: BorderRadius.circular(IqraRadius.rCard),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(IqraRadius.rCard),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(IqraRadius.rCard),
          border: Border.all(color: edge),
        ),
        padding: const EdgeInsets.symmetric(
            horizontal: IqraSpace.s4, vertical: IqraSpace.s3),
        child: child,
      ),
    ),
  );
}

/// A. Two lines in one lavender card, the Hijri on top in the accent ink.
class VariantA extends StatelessWidget {
  const VariantA({super.key});
  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return _card(
      context,
      onTap: () {},
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(fmtHijriDate(kHijri, kToday),
                    style: t.titleMedium?.copyWith(
                        color: p.onAccentContainer, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(fmtGregorian(kToday),
                    style: t.bodySmall?.copyWith(color: p.inkSecondary)),
              ],
            ),
          ),
          Icon(Icons.calendar_month_outlined,
              size: 20, color: p.onAccentContainer),
        ],
      ),
    );
  }
}

/// B. Two columns, each its own tap: Hijri on the right, Gregorian on the left.
class VariantB extends StatelessWidget {
  const VariantB({super.key});
  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    Widget cell(String top, String bottom, VoidCallback tap) => Expanded(
          child: InkWell(
            onTap: tap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(top,
                    style: t.titleSmall?.copyWith(
                        color: p.onAccentContainer,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 1),
                Text(bottom,
                    style: t.labelSmall?.copyWith(color: p.inkSecondary)),
              ],
            ),
          ),
        );
    return _card(
      context,
      child: Row(
        children: <Widget>[
          cell(fmtHijriDate(kHijri, kToday), Tr.t('التقويم الهجري'), () {}),
          Container(width: 1, height: 34, color: p.hairline),
          const SizedBox(width: IqraSpace.s4),
          cell(fmtGregorian(kToday), Tr.t('التقويم الميلادي'), () {}),
        ],
      ),
    );
  }
}

/// C. One quiet row: a small calendar glyph, the two dates side by side, the
/// shortest of the three so it cannot compete with the next prayer.
class VariantC extends StatelessWidget {
  const VariantC({super.key});
  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return _card(
      context,
      onTap: () {},
      child: Row(
        children: <Widget>[
          Icon(Icons.event_outlined, size: 18, color: p.onAccentContainer),
          const SizedBox(width: IqraSpace.s3),
          Flexible(
            child: Text(fmtHijriDate(kHijri, kToday),
                style: t.titleSmall?.copyWith(
                    color: p.onAccentContainer, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: IqraSpace.s3),
          Text(fmtGregorian(kToday),
              style: t.labelSmall?.copyWith(color: p.inkSecondary)),
          const Spacer(),
          Icon(Icons.chevron_left, size: 18, color: p.inkTertiary),
        ],
      ),
    );
  }
}

/// The calendar A opens: one screen, two months, a segmented switch on top.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.hijri});
  final bool hijri;

  static const List<String> _weekdays = <String>[
    'ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س', // Sat..Fri, the Egyptian week
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    // The month's own days, from the Hijri service for the Hijri grid and from
    // the calendar for the Gregorian one.
    final List<({int day, DateTime date})> days = <({int day, DateTime date})>[];
    if (hijri) {
      DateTime d = kToday.subtract(Duration(days: kHijri.day - 1));
      while (true) {
        final HijriDate h = HijriService.instance.dateOf(d);
        if (h.month != kHijri.month || h.year != kHijri.year) break;
        days.add((day: h.day, date: d));
        d = d.add(const Duration(days: 1));
      }
    } else {
      final int len = DateTime(kToday.year, kToday.month + 1, 0).day;
      for (int i = 1; i <= len; i++) {
        days.add((day: i, date: DateTime(kToday.year, kToday.month, i)));
      }
    }
    final int firstWeekday = days.first.date.weekday % 7; // Sat = 0
    final String title = hijri
        ? '${kHijri.monthName} ${ar('${kHijri.year}')} هـ'
        : Tr.t('ديسمبر ٢٠٢٦');
    return Scaffold(
      backgroundColor: p.surface,
      appBar: AppBar(title: Text(hijri ? Tr.t('التقويم الهجري') : Tr.t('التقويم الميلادي'))),
      body: Padding(
        padding: const EdgeInsets.all(IqraSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _pill(context, Tr.t('هجري'), hijri),
                ),
                const SizedBox(width: IqraSpace.s3),
                Expanded(
                  child: _pill(context, Tr.t('ميلادي'), !hijri),
                ),
              ],
            ),
            const SizedBox(height: IqraSpace.s5),
            Text(title,
                textAlign: TextAlign.center,
                style: t.titleLarge?.copyWith(color: p.ink)),
            const SizedBox(height: IqraSpace.s4),
            Row(
              children: <Widget>[
                for (final String w in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(w,
                          style: t.labelSmall?.copyWith(color: p.inkTertiary)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: IqraSpace.s2),
            Expanded(
              child: GridView.count(
                crossAxisCount: 7,
                children: <Widget>[
                  for (int i = 0; i < firstWeekday; i++) const SizedBox.shrink(),
                  for (final ({int day, DateTime date}) d in days)
                    Center(
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: d.date == kToday
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.accentContainer,
                                border: Border.all(color: p.accent),
                              )
                            : null,
                        child: Text(ar('${d.day}'),
                            style: t.bodyMedium?.copyWith(
                                color: d.date == kToday ? p.ink : p.inkSecondary,
                                fontWeight: d.date == kToday
                                    ? FontWeight.w700
                                    : FontWeight.w400)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, String label, bool on) {
    final IqraPalette p = context.midad;
    final TextTheme t = Theme.of(context).textTheme;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: on ? p.accentContainer : p.surfaceSunken,
        border: Border.all(color: on ? p.accent : p.hairline),
      ),
      child: Text(label,
          style: t.labelLarge?.copyWith(color: on ? p.ink : p.inkSecondary)),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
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
  });

  Future<void> shot(WidgetTester tester, String name, Widget body,
      double scale) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final GlobalKey key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(
          key: key,
          child: Directionality(
              textDirection: TextDirection.rtl,
              child: w ?? const SizedBox.shrink()),
        ),
      ),
      home: body,
    ));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final File f = File('/downloads/$name.png');
      f.writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT ${f.path}');
    });
  }

  /// The three variants stacked, each with the prayer hero underneath so the
  /// card is judged in the place it will live.
  Widget sheet() => Builder(builder: (BuildContext context) {
        final IqraPalette p = context.midad;
        return Scaffold(
          backgroundColor: p.surface,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(IqraSpace.s5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const VariantA(),
                  const SizedBox(height: IqraSpace.s4),
                  const VariantB(),
                  const SizedBox(height: IqraSpace.s4),
                  const VariantC(),
                  const SizedBox(height: IqraSpace.s5),
                  Container(
                    padding: const EdgeInsets.all(IqraSpace.s4),
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(IqraRadius.rCard),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(Tr.t('الصلاة القادمة'), style: Theme.of(context).textTheme.labelSmall),
                        Text('العصر ٢:٤٣ م', style: Theme.of(context).textTheme.headlineSmall),
                        Text('بقي ٢ س ٤٣ د', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      });

  testWidgets('variants', (WidgetTester tester) async {
    await shot(tester, 'datecard-variants-1.0', sheet(), 1.0);
    await shot(tester, 'datecard-variants-1.3', sheet(), 1.3);
  });

  testWidgets('calendars', (WidgetTester tester) async {
    await shot(tester, 'datecard-calendar-hijri-1.0',
        const CalendarScreen(hijri: true), 1.0);
    await shot(tester, 'datecard-calendar-greg-1.0',
        const CalendarScreen(hijri: false), 1.0);
    await shot(tester, 'datecard-calendar-hijri-1.3',
        const CalendarScreen(hijri: true), 1.3);
  });
}
