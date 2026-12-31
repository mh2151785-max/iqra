// Changing surah inside the reader replaces the page under the reader; it does
// not stack a second reader.
//
// What he saw: he opened a surah from the index the reader itself opens, then
// another, and the back button walked him out through every surah he had
// looked at, one press each, before it left the reader. The cause was one push
// per surah onto the root navigator. This asserts the navigator depth, because
// that is the thing that was wrong - not the page number on screen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/mushaf_pagination.dart' show MushafLayout;
import 'package:iqra/ui/quran_page.dart'
    show ReaderPage, openReader, cacheSurahNames;

Future<void> _loadFont(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

/// Counts the routes pushed on the navigator the reader lives on.
class _Counter extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
    super.didPush(route, previousRoute);
  }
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
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('two surah changes leave one reader on the stack', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final _Counter counter = _Counter();
    final GlobalKey homeKey = GlobalKey();

    await tester.pumpWidget(MaterialApp(
      navigatorObservers: <NavigatorObserver>[counter],
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        key: homeKey,
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => openReader(context, page: 1),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await settle(tester, 600);
    expect(find.byType(ReaderPage), findsOneWidget);
    final int afterOpen = counter.pushes;

    // Change surah twice, from the reader's own context - the way the index
    // does it.
    BuildContext inReader() => tester.element(find.byType(ReaderPage));
    openReader(inReader(), surah: 2);
    await settle(tester, 400);
    openReader(inReader(), surah: 18);
    await settle(tester, 900);

    expect(counter.pushes, afterOpen,
        reason: 'changing surah must not push another route');
    expect(find.byType(ReaderPage), findsOneWidget,
        reason: 'one reader on the stack, always');
    // And it really moved: al-Kahf does not begin on the page al-Baqarah does.
    final int kahfPage = MushafLayout.instance.pageOfAyah(18, 1);
    // ignore: avoid_print
    print('TITLES ${tester.widgetList<Text>(find.byType(Text)).map((Text t) => t.data ?? '').where((String d) => d.startsWith('صفحة')).toList()}');
    // The bar names the surah, its place, its ayah count and the juz; the page
    // number lives in the mushaf's own band. What matters is that the reader
    // really moved to the page al-Kahf opens on.
    final PageController c =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    expect(c.page?.round(), kahfPage - 1,
        reason: 'the reader turned to the page that holds the surah he chose');
    expect(find.textContaining('كَهْف'), findsWidgets,
        reason: 'the band above the page names al-Kahf');
  });
}
