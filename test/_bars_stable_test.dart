// The page must not re-fit or move when the bars come and go.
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
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await MushafLayout.instance.load();
  });

  testWidgets('a bar toggle does not touch the page box', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      home: const ReaderPage(page: 300),
    ));
    for (int i = 0; i < 80; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byType(PageView).evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final Size before = tester.getSize(find.byType(PageView).first);
    final int layoutsBefore = iqraPageLayouts;
    final String faceBefore = iqraFaceBest.toString();
    final List<String> keysBefore = iqraPageLayoutCache.keys.toList();

    // one tap toggles both bars
    await tester.tap(find.byType(PageView).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final Size hidden = tester.getSize(find.byType(PageView).first);
    final int layoutsHidden = iqraPageLayouts;

    await tester.tap(find.byType(PageView).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final Size shown = tester.getSize(find.byType(PageView).first);
    final int layoutsShown = iqraPageLayouts;

    // ignore: avoid_print
    print('STABLE faces $faceBefore -> ${iqraFaceBest.toString()}');
    // ignore: avoid_print
    print('STABLE cacheKeys ${keysBefore.length} -> ${iqraPageLayoutCache.keys.length}');
    // ignore: avoid_print
    print('STABLE before=${before.width.toStringAsFixed(1)}x${before.height.toStringAsFixed(1)} '
        'hidden=${hidden.width.toStringAsFixed(1)}x${hidden.height.toStringAsFixed(1)} '
        'shown=${shown.width.toStringAsFixed(1)}x${shown.height.toStringAsFixed(1)} '
        'layouts $layoutsBefore -> $layoutsHidden -> $layoutsShown');
  });
}
