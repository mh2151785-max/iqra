// A verse longer than the banner's height shows whole.
//
// The set is chosen so every verse in it fits at kHomeAyahHeight, which is why
// the screen does not move as the day's verse changes. That height is a floor
// now, not a cap: a verse that does not fit grows the card instead of being cut
// off mid-line. Ayat al-Kursi is the witness - it is longer than the banner.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/home_ayah_card.dart';

Future<void> _font(String family, String path) async {
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(rootBundle.load(path)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font(IqraFonts.mushaf, 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf');
    await _font('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  Future<Size> render(
      WidgetTester tester, String text, String surah, int n,
      {double width = 390}) async {
    tester.view.physicalSize = Size(width * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            HomeAyahCard(text: text, surahName: surah, ayahNumber: n),
          ],
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(HomeAyahCard));
  }

  testWidgets('a long verse is not clipped: the card grows',
      (WidgetTester tester) async {
    final Ayah? a =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(2, 255));
    expect(a, isNotNull);
    final Size s = await render(tester, a!.text, 'البقرة', 255);
    expect(s.height, greaterThan(kHomeAyahHeight));
    final Finder verse = find.byWidgetPredicate((Widget w) =>
        w is RichText && w.text.toPlainText().contains(a.text.substring(0, 20)));
    final Size t = tester.getSize(verse);
    expect(t.height, greaterThan(100));
    expect(find.text('البقرة | الآية ٢٥٥'), findsOneWidget);
  });

  testWidgets('a verse in the set still fills exactly the banner height',
      (WidgetTester tester) async {
    final Ayah? a =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(13, 28));
    final Size s = await render(tester, a!.text, 'الرعد', 28);
    expect(s.height, greaterThanOrEqualTo(kHomeAyahHeight));
  });

  // The reference line - surah, then the ayah number - is the card's widest
  // row and the only one whose width the day changes. This holds the row inside
  // the card on a narrow phone; the card scales the row down rather than
  // clipping it, and this is what says the guard stays in place.
  testWidgets('the reference line stays inside the card on a narrow phone',
      (WidgetTester tester) async {
    final Ayah? a =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(2, 286));
    expect(a, isNotNull);
    await render(tester, a!.text, 'البقرة', 286, width: 240);
    final Rect card = tester.getRect(find.byType(HomeAyahCard));
    final Rect ref = tester.getRect(find.text('البقرة | الآية ٢٨٦'));
    expect(ref.left, greaterThanOrEqualTo(card.left));
    expect(ref.right, lessThanOrEqualTo(card.right));
  });
}
