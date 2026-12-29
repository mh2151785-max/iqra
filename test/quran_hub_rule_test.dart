// The hub card's rule: it draws on every entry to the Quran list, and on
// nothing else.
//
// The owner's words on 27 December: «مش كل ما ادخل علي قائمة القرآن» - it was
// playing once per launch, and he wanted it every time he comes to the list.
// The distinction that matters is entered versus rebuilt: a state change, a
// scroll or a settings change while he is on the screen must not restart the
// line mid-look, and only a tab switch or a return from a surah may. This test
// reads the drawn width of the rule itself, so it measures the motion rather
// than a flag about the motion.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/entries.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage, cacheSurahNames;

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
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
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  const ValueKey<String> rule = ValueKey<String>('hub-rule');

  // skipOffstage: false because the third case asks what the rule is doing
  // while a pushed route covers the hub - the widget is still in the tree, it
  // is only offstage, and the default finder refused to see it at all.
  double drawn(WidgetTester tester) => tester
      .widget<FractionallySizedBox>(find.byKey(rule, skipOffstage: false))
      .widthFactor!;

  Future<void> pumpHub(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      navigatorObservers: <NavigatorObserver>[QuranEntry.routes],
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const QuranPage(),
    ));
    await tester.pump();
  }

  testWidgets('it draws when the list first appears', (WidgetTester tester) async {
    await pumpHub(tester);
    expect(drawn(tester), lessThan(0.2),
        reason: 'the rule starts undrawn, not already drawn');
    await tester.pump(const Duration(milliseconds: 350));
    final double mid = drawn(tester);
    expect(mid, greaterThan(0.2));
    expect(mid, lessThan(1.0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(drawn(tester), 1.0);
    // ignore: avoid_print
    print('RULE first appearance: mid=${mid.toStringAsFixed(3)} end=1.000');
  });

  testWidgets('an entry to the list draws it again', (WidgetTester tester) async {
    await pumpHub(tester);
    await tester.pump(const Duration(milliseconds: 800));
    expect(drawn(tester), 1.0);
    QuranEntry.entered();
    await tester.pump();
    expect(drawn(tester), lessThan(0.2),
        reason: 'an entry restarts the rule from the surah end');
    await tester.pump(const Duration(milliseconds: 800));
    expect(drawn(tester), 1.0);
  });

  testWidgets('a rebuild does not restart it', (WidgetTester tester) async {
    await pumpHub(tester);
    await tester.pump(const Duration(milliseconds: 800));
    expect(drawn(tester), 1.0);
    // A settings change rebuilds the page while he is on it.
    await Settings.instance
        .setDailyMessageNotify(Settings.instance.dailyMessageNotify);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(drawn(tester), 1.0,
        reason: 'a rebuild is not an entry: the line must not restart mid-look');
  });

  testWidgets('coming back from a surah draws it again', (WidgetTester tester) async {
    await pumpHub(tester);
    await tester.pump(const Duration(milliseconds: 800));
    expect(drawn(tester), 1.0);

    final NavigatorState nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Center(child: Text('سورة'))),
    ));
    await tester.pumpAndSettle();
    expect(drawn(tester), 1.0, reason: 'the hub is covered, not re-entered');

    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(drawn(tester), lessThan(1.0),
        reason: 'a return from a surah is an entry: the rule draws again');
    await tester.pump(const Duration(milliseconds: 500));
    expect(drawn(tester), 1.0);
  });
}
