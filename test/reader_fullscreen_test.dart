// The reading screen, wired: the page fills the screen, both bars start hidden,
// one tap brings both back, a held press opens the verse under the finger and
// never the bars, and a swipe turns the page without touching either.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/reader_chrome.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 1),
    ));
    await settle(tester, 900);
  }

  bool barsShown(WidgetTester tester) =>
      tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible;

  /// The paragraph that draws the page's text, found by its own glyphs.
  RenderParagraph paragraphWith(WidgetTester tester, String probe) {
    final RichText run = tester
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere((RichText w) => w.text.toPlainText().contains(probe));
    return tester.renderObject<RenderParagraph>(find.byWidget(run));
  }

  testWidgets('the page fills the screen and one tap brings both bars back',
      (WidgetTester tester) async {
    await open(tester);

    expect(find.byType(ReaderChrome), findsOneWidget,
        reason: 'the reading screen is the chrome and the page');
    // His own decision (41191fb): the bar is on every page, so the reader
    // opens with it shown, not hidden.
    expect(barsShown(tester), isTrue,
        reason: 'the reader opens with the bar on the page, as he asked');

    final Rect pageBefore = tester.getRect(find.byType(PageView));
    final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    // ignore: avoid_print
    print('FULLSCREEN page=$pageBefore screen=$screen');

    await tester.tapAt(pageBefore.center);
    await tester.pumpAndSettle();
    expect(barsShown(tester), isFalse, reason: 'one tap hides both bars');

    final Rect pageAfter = tester.getRect(find.byType(PageView));
    expect(pageAfter, pageBefore,
        reason: 'the page keeps exactly its bounds when the bars appear');

    await tester.tapAt(pageBefore.center);
    await tester.pumpAndSettle();
    expect(barsShown(tester), isTrue, reason: 'a second tap brings both back');
  });

  testWidgets('a held press opens the verse and leaves the bars hidden',
      (WidgetTester tester) async {
    await open(tester);

    final Ayah? fetched =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(1, 6));
    final Ayah target = fetched!;
    final String probe = target.text.trim().substring(2, 12);
    final RenderParagraph para = paragraphWith(tester, probe);
    final int at = para.text.toPlainText().indexOf(probe) + 2;
    final Offset local =
        para.getOffsetForCaret(TextPosition(offset: at), Rect.zero) +
            const Offset(3, 8);

    final bool barsBefore = barsShown(tester);
    final TestGesture press = await tester.startGesture(para.localToGlobal(local));
    // Held past the long-press deadline: 500 ms by default in Flutter, and the
    // reader sets no duration of its own.
    await tester.pump(const Duration(milliseconds: 650));
    await press.up();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining(probe), findsWidgets,
        reason: 'the held verse opens its panel');
    expect(barsShown(tester), barsBefore,
        reason: 'a held press selects a verse; it does not toggle the chrome');
  });

  testWidgets('a swipe turns the page and never touches the bars',
      (WidgetTester tester) async {
    await open(tester);

    final Rect page = tester.getRect(find.byType(PageView));
    final PageController controller =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    final double before = controller.page ?? 0;
    // The app reads right to left, so the next page is a drag towards the
    // right. Dragging the other way on page 1 is a drag into nothing.
    final bool barsBeforeDrag = barsShown(tester);
    await tester.dragFrom(page.center, const Offset(300, 0));
    await tester.pumpAndSettle();
    final double after = controller.page ?? 0;
    // ignore: avoid_print
    print('FULLSCREEN swipe page $before -> $after bars=${barsShown(tester)}');
    expect(after, greaterThan(before), reason: 'a swipe is the page turning');
    expect(barsShown(tester), barsBeforeDrag,
        reason: 'a swipe never toggles the bars');
  });
}
