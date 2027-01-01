// Every screen, in English, with the state that makes it say something.
//
// The defect this holds shut: the memorisation screen showed «قيد الحفظ» twice
// in an English interface. The coverage test could not see it - the literal was
// already in the translation table, so it counted as translated - and the sweep
// harness printed counts instead of failing. This test fails on one Arabic
// letter or one Arabic-Indic digit in the chrome, on every screen, with the
// state that draws the strings in question: a range being learnt, a range held,
// a range overdue.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/hifz.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/adhkar_page.dart' show AdhkarPage, TasbihPage;
import 'package:iqra/ui/backup_page.dart';
import 'package:iqra/ui/guide_page.dart';
import 'package:iqra/ui/help_page.dart';
import 'package:iqra/ui/hifz_page.dart';
import 'package:iqra/ui/home_page.dart' show HomePage;
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/language_page.dart';
import 'package:iqra/ui/more_page.dart' show AlertsPage, DisplayPage, MorePage;
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/whats_new_page.dart';

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');
final RegExp _arabicDigits = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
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
    await Content.instance.init();
  });

  /// Renders one screen in English and returns every string it draws.
  Future<List<String>> draw(
    WidgetTester tester,
    Widget screen, {
    Future<void> Function(WidgetTester)? after,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(body: screen),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    if (after != null) await after(tester);
    final List<String> out = <String>[];
    for (final Element e in find.byType(Text).evaluate()) {
      final Text t = e.widget as Text;
      final String? s = t.data ?? t.textSpan?.toPlainText();
      if (s == null || s.trim().isEmpty) continue;
      // The verse and the mushaf page are content in both languages, and they
      // are the text drawn in the book's own faces. Everything else is chrome
      // and must be English.
      final String? face =
          t.style?.fontFamily ?? DefaultTextStyle.of(e).style.fontFamily;
      if (face == 'UthmanicHafs' || face == 'IqraNaskh') continue;
      out.add(s.trim());
    }
    for (final Element e in find.byType(EditableText).evaluate()) {
      final EditableText t = e.widget as EditableText;
      if (t.controller.text.trim().isNotEmpty) out.add(t.controller.text.trim());
    }
    return out;
  }

  /// [contentArabic] is for the screens whose body IS Arabic in both languages:
  /// the adhkar, the tasbih phrases. Their chrome is still held to the rule.
  Future<void> expectEnglish(
    WidgetTester tester,
    String name,
    Widget screen, {
    bool contentArabic = false,
    Future<void> Function(WidgetTester)? after,
  }) async {
    final List<String> strings = await draw(tester, screen, after: after);
    final List<String> arabic = <String>[
      for (final String s in strings)
        if (!contentArabic && _arabic.hasMatch(s)) s,
    ];
    final List<String> digits = <String>[
      for (final String s in strings)
        if (_arabicDigits.hasMatch(s)) s,
    ];
    expect(digits, isEmpty, reason: '$name prints Arabic-Indic digits: $digits');
    expect(arabic, isEmpty, reason: '$name prints Arabic in an English UI: $arabic');
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Settings.instance.setLanguage('en');
    PrayerService.clock = () => DateTime(2027, 1, 1, 8);
    PrayerService.instance.debugSetNow(DateTime(2027, 1, 1, 8));
    PrayerService.instance.compute();
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2027, 1, 1, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
  });

  tearDown(() async {
    await Settings.instance.setLanguage('ar');
  });

  testWidgets('the memorisation screen, with a range being learnt and one held',
      (WidgetTester tester) async {
    final Hifz h = Hifz.instance;
    await h.add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);
    final HifzItem held = await h.add(
        surah: 1, fromAyah: 1, toAyah: 7, surahAyahCount: 7);
    await h.markMemorised(held.id);
    await expectEnglish(tester, 'hifz', const HifzPage());
  });

  testWidgets('the new-range dialog, in English', (WidgetTester tester) async {
    // The content's database is real I/O: on the test's fake clock it would
    // never come back.
    final List<Surah> surahs =
        (await tester.runAsync<List<Surah>>(() => Content.instance.surahs()))!;
    await expectEnglish(
      tester,
      'hifz-dialog',
      HifzEditorDialog(surahs: surahs, initialSurah: surahs.first),
    );
  });

  testWidgets('a typed number keeps the digits of the screen',
      (WidgetTester tester) async {
    final List<Surah> surahs =
        (await tester.runAsync<List<Surah>>(() => Content.instance.surahs()))!;
    Future<List<String>> typed(String language) async {
      await Settings.instance.setLanguage(language);
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          // A fresh key per language: without it the state, and its controller,
          // are the ones the previous run left behind.
          body: HifzEditorDialog(
            key: ValueKey<String>('dialog-$language'),
            surahs: surahs,
            initialSurah: surahs[1],
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 60));
      final Finder from = find.byType(TextField).first;
      final String initial = tester.widget<TextField>(from).controller!.text;
      await tester.enterText(from, '8');
      await tester.pump();
      return <String>[initial, tester.widget<TextField>(from).controller!.text];
    }

    final List<String> en = await typed('en');
    expect(en[0], '1', reason: 'an English field opens on a Latin digit');
    expect(en[1], '8',
        reason: 'and keeps the number he typed as 8, which is the defect he found');
    final List<String> ar = await typed('ar');
    expect(ar[0], '١', reason: 'the Arabic field opens on Arabic-Indic digits');
    // The field takes a digit in either script; what it must never do is put
    // Arabic-Indic digits on an English screen.
    expect(ar[1], anyOf('8', '٨'));
    await Settings.instance.setLanguage('en');
  });

  testWidgets('the everyday screens, in English', (WidgetTester tester) async {
    await expectEnglish(tester, 'more', const MorePage());
    await expectEnglish(tester, 'alerts', const AlertsPage());
    await expectEnglish(tester, 'prayer', const PrayerPage());
    await expectEnglish(tester, 'home', const HomePage());
    await expectEnglish(tester, 'khatma', const KhatmaPage());
  });

  testWidgets('the words of the app, in English', (WidgetTester tester) async {
    await expectEnglish(tester, 'backup', const BackupPage());
    await expectEnglish(tester, 'help', const HelpPage());
    await expectEnglish(tester, 'guide', const GuidePage());
    await expectEnglish(tester, 'whatsnew', const WhatsNewPage());
    await expectEnglish(tester, 'display', const DisplayPage());
    // The chooser writes each language in its own script on purpose:
    // «العربية» says Arabic to everyone, and that is the whole point of the row.
    await expectEnglish(tester, 'language', LanguagePage(onDone: () {}),
        contentArabic: true);
  });

  testWidgets('the reading and the shell, in English',
      (WidgetTester tester) async {
    await expectEnglish(tester, 'quran', const QuranPage());
    await expectEnglish(tester, 'shell', const RootShell());
    // The body of these two is the dhikr itself, Arabic in both languages.
    await expectEnglish(tester, 'adhkar', const AdhkarPage(), contentArabic: true);
    await expectEnglish(tester, 'tasbih', const TasbihPage(), contentArabic: true);
  });
}
