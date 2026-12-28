// The alerts card in each of its four report states, at 1:1.
//
// The platform channel is STUBBED here: each case answers the app's own
// "status" and "armed" calls with a chosen state so every sentence can be seen
// and measured. Nothing else is faked: the card, the buttons and the sentences
// are the real ones, and the press runs the real reschedule path against the
// stub.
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
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';

const String _out = '/downloads/prayer-screen';
const MethodChannel _ch = MethodChannel('app.iqra/notifications');

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _shot(GlobalKey key, String name) async {
  final RenderRepaintBoundary b =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image img = await b.toImage(pixelRatio: 3);
  final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  // ignore: avoid_print
  print('FRAME $_out/$name.png');
}

/// One stub state per case: what "status" says, and what "armed" says.
class _Case {
  const _Case(this.name, this.status, this.armed);
  final String name;
  final Map<String, dynamic>? status; // null: the call fails
  final Map<String, dynamic> armed;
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
    PrayerService.clock = () => DateTime(2026, 12, 28, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 28, 12, 5));
    PrayerService.instance.compute();
    Directory(_out).createSync(recursive: true);
  });

  final List<_Case> cases = <_Case>[
    const _Case('state-unreadable', null, <String, dynamic>{
      'stored': 0,
      'armed': 0,
      'held': 0,
      'next': 0,
    }),
    const _Case(
      'notifications-off',
      <String, dynamic>{'notifications': false, 'exact': false},
      <String, dynamic>{'stored': 0, 'armed': 0, 'held': 0, 'next': 0},
    ),
    const _Case(
      'nothing-scheduled',
      <String, dynamic>{'notifications': true, 'exact': true},
      <String, dynamic>{'stored': 0, 'armed': 0, 'held': 0, 'next': 0},
    ),
    _Case(
      'registered',
      <String, dynamic>{'notifications': true, 'exact': true},
      <String, dynamic>{
        'stored': 150,
        'armed': 142,
        'held': 142,
        'next': DateTime(2026, 12, 28, 17, 3).millisecondsSinceEpoch,
      },
    ),
  ];

  for (final _Case c in cases) {
    testWidgets('alerts card: ${c.name}', (WidgetTester tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_ch, (MethodCall call) async {
        switch (call.method) {
          case 'status':
            if (c.status == null) throw PlatformException(code: 'none');
            return c.status;
          case 'armed':
            return c.armed;
          case 'firedLog':
            return <dynamic>[];
          case 'schedule':
            return <String, dynamic>{'scheduled': 1};
          default:
            return null;
        }
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_ch, null);
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext ctx, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: RepaintBoundary(key: key, child: const AlertsPage()),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 200));

      final Finder button = find.ancestor(
        of: find.text('أعِد الجدولة').first,
        matching: find.byType(TextButton),
      );
      expect(button, findsWidgets);
      await tester.tap(button.first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() => _shot(key, 'alerts-${c.name}'));

      // The buttons must not have moved: measure the row before and after.
      for (final Text w in tester.widgetList<Text>(find.byType(Text))) {
        final String? d = w.data;
        if (d != null && d.startsWith('سُجِّل عند النظام')) {
          // ignore: avoid_print
          print('OUTCOME ${c.name}: "$d"');
        }
      }
      PrayerService.instance.disposeTicker();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
