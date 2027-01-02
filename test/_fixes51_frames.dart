// The four screens the audit changed, rendered so they can be read.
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

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/help_page.dart';
import 'package:iqra/ui/hifz_page.dart';
import 'package:iqra/ui/quran_page.dart' show NotesPage;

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
  final GlobalKey rootKey = GlobalKey();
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2027, 1, 2, 14, 49);
    PrayerService.instance.debugSetNow(DateTime(2027, 1, 2, 14, 49));
    PrayerService.instance.compute();
  });

  Future<void> snap(WidgetTester tester, String name) async {
    final Object? exc = tester.takeException();
    // ignore: avoid_print
    if (exc != null) print('EXC $name: $exc');
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('SHOT $name');
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(key: rootKey, child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: page,
    )));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('hifz explainer', (WidgetTester tester) async {
    Settings.instance.language = 'ar';
    await show(tester, const HifzPage());
    await tester.tap(find.text(Tr.t('كيف يعمل الحفظ؟')).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await snap(tester, 'f51-1-hifz-explainer');
  });

  testWidgets('help bookmarks', (WidgetTester tester) async {
    Settings.instance.language = 'ar';
    await show(tester, const Scaffold(body: HelpPage()));
    await tester.scrollUntilVisible(
        find.text('على أي شيء أضع علامة؟ وكيف أكتب ملاحظة؟'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('على أي شيء أضع علامة؟ وكيف أكتب ملاحظة؟'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
    await tester.pump(const Duration(milliseconds: 300));
    await snap(tester, 'f51-2-help-bookmarks');
  });

  testWidgets('help privacy', (WidgetTester tester) async {
    Settings.instance.language = 'ar';
    await show(tester, const Scaffold(body: HelpPage()));
    await tester.scrollUntilVisible(
        find.text('هل يحتاج التطبيق حسابًا؟ وما الذي يخرج من الجهاز؟'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('هل يحتاج التطبيق حسابًا؟ وما الذي يخرج من الجهاز؟'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
    await tester.pump(const Duration(milliseconds: 300));
    await snap(tester, 'f51-3-help-privacy');
  });

  testWidgets('notes in english', (WidgetTester tester) async {
    Settings.instance.language = 'en';
    await show(tester, const NotesPage());
    await snap(tester, 'f51-4-notes-en');
    Settings.instance.language = 'ar';
  });
}
