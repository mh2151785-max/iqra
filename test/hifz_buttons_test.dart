// The two answers are one pair, not a recommendation and an escape.
//
// The owner saw «نعم» filled navy beside «لا» outlined on white and said the two
// buttons must be identical: same width, same height, same 1 dp border, same
// white ground, same ink and weight. This holds that, and holds it again with
// the text scaled up, because the failure mode is one button growing wider than
// the other when a label gets longer.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/hifz.dart';
import 'package:iqra/ui/daily_hifz_sheet.dart';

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
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer))))
        .load();
    await Content.instance.init();
  });

  Future<void> open(WidgetTester tester, {double scale = 1.0}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    await DailyHifz.instance.init();
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2026, 12, 27, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
    await h.add(surah: 2, fromAyah: 4, toAyah: 9, surahAyahCount: 286);

    // The sheet is the fallback now: the sitting opens the lesson for any range
    // he is memorising, and the yes/no sheet is what is left for yesterday's
    // home ayah. The two answers are still one pair, so the sheet is built
    // directly and held to the same rule.
    // The question is read from the content's own database, and a widget test's
    // fake clock never lets a real query finish: it runs in real time here, the
    // way the framework asks for I/O.
    final HifzSession? session = await tester.runAsync<HifzSession?>(
      () => DailyHifz.instance.session(DateTime(2026, 12, 27, 8)),
    );
    expect(session, isNotNull);

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: Scaffold(
        body: dailyHifzSheetForTest(
          session: session!,
          now: DateTime(2026, 12, 27, 8),
        ),
      ),
    ));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final double scale in <double>[1.0, 2.0]) {
    testWidgets('the two answers are identical at scale $scale', (
      WidgetTester tester,
    ) async {
      await open(tester, scale: scale);
      final Finder yes = find.widgetWithText(OutlinedButton, 'حفظته');
      final Finder no = find.widgetWithText(OutlinedButton, 'يحتاج مراجعة');
      expect(yes, findsOneWidget);
      expect(no, findsOneWidget);
      expect(find.byType(FilledButton), findsNothing,
          reason: 'no answer is the filled one');

      final Size a = tester.getSize(yes);
      final Size b = tester.getSize(no);
      expect(a.width, b.width, reason: 'one answer cannot be wider');
      expect(a.height, b.height);

      final OutlinedButton ya = tester.widget<OutlinedButton>(yes);
      final OutlinedButton nb = tester.widget<OutlinedButton>(no);
      final BuildContext c = tester.element(yes);
      final ButtonStyle sa = ya.style!;
      final ButtonStyle sb = nb.style!;
      final IqraPalette p = c.midad;
      expect(sa.backgroundColor?.resolve(<WidgetState>{}),
          p.surface);
      expect(sb.backgroundColor?.resolve(<WidgetState>{}),
          p.surface);
      expect(sa.side?.resolve(<WidgetState>{})?.width, 1);
      expect(sa.side?.resolve(<WidgetState>{})?.color,
          sb.side?.resolve(<WidgetState>{})?.color);
      expect(sa.foregroundColor?.resolve(<WidgetState>{}),
          sb.foregroundColor?.resolve(<WidgetState>{}));
      expect(sa.textStyle?.resolve(<WidgetState>{})?.fontWeight,
          sb.textStyle?.resolve(<WidgetState>{})?.fontWeight);
      expect(sa.shape?.resolve(<WidgetState>{}),
          sb.shape?.resolve(<WidgetState>{}));
      // One row: same top, same height.
      expect(tester.getTopLeft(yes).dy, tester.getTopLeft(no).dy);
    });
  }

  testWidgets('the answered sheet\'s two buttons are one shape too', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('حفظته'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final Finder openInMushaf =
        find.widgetWithText(OutlinedButton, 'افتح في المصحف');
    final Finder done = find.widgetWithText(OutlinedButton, 'تم');
    expect(openInMushaf, findsOneWidget);
    expect(done, findsOneWidget);
    expect(find.byType(TextButton), findsNothing,
        reason: 'no bare text button beside an outlined one');

    final Size a = tester.getSize(openInMushaf);
    final Size b = tester.getSize(done);
    expect(a.width, b.width, reason: 'the pair shares the row evenly');
    expect(a.height, b.height);
    expect(tester.getTopLeft(openInMushaf).dy, tester.getTopLeft(done).dy);

    final ButtonStyle sa =
        tester.widget<OutlinedButton>(openInMushaf).style!;
    final ButtonStyle sb = tester.widget<OutlinedButton>(done).style!;
    expect(sa.side?.resolve(<WidgetState>{})?.color,
        sb.side?.resolve(<WidgetState>{})?.color);
    expect(sa.backgroundColor?.resolve(<WidgetState>{}),
        sb.backgroundColor?.resolve(<WidgetState>{}));
    expect(sa.textStyle?.resolve(<WidgetState>{})?.fontWeight,
        sb.textStyle?.resolve(<WidgetState>{})?.fontWeight);
    expect(sa.shape?.resolve(<WidgetState>{}),
        sb.shape?.resolve(<WidgetState>{}));
  });
}
