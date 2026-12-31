// The language switch: the words and the direction, not just the words.
//
// An English interface inside a right-to-left app is a broken interface, so the
// thing worth testing is that choosing English flips the chrome's direction as
// well as its text, and that going back to Arabic restores both. The content is
// not part of this: the mushaf and the adhkar stay Arabic either way.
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
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/more_page.dart';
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
    await Content.instance.init();
    // Today's memorisation question is seeded as already shown. This file is
    // about the language control, and the sheet the shell raises on a cold
    // start would sit over the More page and swallow the tap: the finder still
    // found «English» behind the barrier and the tap landed on the scrim.
    await DailyHifz.instance.init();
    await DailyHifz.instance.markShown(DateTime.now());
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    // Exactly what the app does: the whole app is rebuilt when the settings
    // change, and the chrome's direction comes from the chosen language.
    await tester.pumpWidget(AnimatedBuilder(
      animation: Settings.instance,
      builder: (BuildContext context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: Tr.dir,
          child: w ?? const SizedBox.shrink(),
        ),
        home: const RootShell(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('Arabic is the default, with Arabic tabs and a right-to-left chrome',
      (WidgetTester tester) async {
    Settings.instance.language = 'ar';
    await pumpShell(tester);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المزيد'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    // The direction that actually wraps the chrome: `find.byType(...).first`
    // picked MaterialApp's own Localizations direction, which follows the
    // device locale and sits above the app's own Directionality - the app was
    // right and the finder read the wrong widget.
    final Directionality d = tester.widget<Directionality>(find
        .ancestor(
            of: find.byType(RootShell), matching: find.byType(Directionality))
        .first);
    expect(d.textDirection, TextDirection.rtl);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('English changes the words and the direction together',
      (WidgetTester tester) async {
    Settings.instance.language = 'en';
    addTearDown(() => Settings.instance.language = 'ar');
    await pumpShell(tester);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Prayer'), findsOneWidget);
    expect(find.text('Quran'), findsOneWidget);
    expect(find.text('Adhkar'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('الرئيسية'), findsNothing);
    // The direction that actually wraps the chrome: `find.byType(...).first`
    // picked MaterialApp's own Localizations direction, which follows the
    // device locale and sits above the app's own Directionality - the app was
    // right and the finder read the wrong widget.
    final Directionality d = tester.widget<Directionality>(find
        .ancestor(
            of: find.byType(RootShell), matching: find.byType(Directionality))
        .first);
    expect(d.textDirection, TextDirection.ltr,
        reason: 'English chrome must run left to right');
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('the language control sits in More and switches the app',
      (WidgetTester tester) async {
    // The row is hidden in shipped builds until the conversion is complete.
    Tr.languageRowEnabled = true;
    addTearDown(() => Tr.languageRowEnabled = false);
    Settings.instance.language = 'ar';
    await pumpShell(tester);
    RootShell.tab.value = 4;
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    // The row shows the language the app is set to; the two choices are in a
    // sheet behind it (owner, 31 December).
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('العربية'), findsWidgets);
    await tester.tap(find.text('اللغة'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('English'), findsOneWidget,
        reason: 'the sheet offers both languages');

    // The frame the owner judges: More in Arabic with the control in it.
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/more-ar.png').writeAsBytesSync(png!.buffer.asUint8List());
    });

    await tester.tap(find.text('English'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(Settings.instance.language, 'en');
    expect(find.text('Language'), findsWidgets,
        reason: 'the row and the open sheet both name it');
    expect(find.text('More'), findsWidgets);
    // Scoped to the page: the Qur'an tab is in the same IndexedStack and keeps
    // its own «المزيد» button until that file is converted.
    expect(
        find.descendant(
            of: find.byType(MorePage), matching: find.text('المزيد')),
        findsNothing);
    // The direction that actually wraps the chrome: `find.byType(...).first`
    // picked MaterialApp's own Localizations direction, which follows the
    // device locale and sits above the app's own Directionality - the app was
    // right and the finder read the wrong widget.
    final Directionality d = tester.widget<Directionality>(find
        .ancestor(
            of: find.byType(RootShell), matching: find.byType(Directionality))
        .first);
    expect(d.textDirection, TextDirection.ltr);
    Settings.instance.language = 'ar';
    // Unmount before the frame's timers are checked: the page keeps a
    // repaint boundary alive and the binding refuses to end a test with a
    // pending timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 12));
  });
}
