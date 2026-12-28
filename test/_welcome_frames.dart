// The launch screen (both variants) and the walkthrough (all four pages) at
// rest, so what the owner is asked to choose between is looked at and not only
// asserted.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/splash_page.dart';
import 'package:iqra/ui/welcome_page.dart';

import 'support/run_dir.dart';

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
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _ff('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<GlobalKey> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 16 * 2);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ));
    return key;
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  /// Lets the asset image decode, then runs the clock out until nothing is
  /// scheduled. The real-time wait is for the image decode only: the animation
  /// lives on the test clock, and a single big pump used to stop the frame
  /// mid-fade because the page change restarted the controller inside it.
  Future<void> settle(WidgetTester tester, [int ms = 700]) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('splash', (WidgetTester tester) async {
    final GlobalKey key = await pump(tester, const SplashPage());
    await settle(tester);
    await shoot(tester, key, 'splash-navy');
  });

  testWidgets('walkthrough, four pages at rest', (WidgetTester tester) async {
    final GlobalKey key =
        await pump(tester, WelcomePage(onStart: () {}));
    await settle(tester);
    await shoot(tester, key, 'walk-1');
    for (int i = 1; i < WelcomeCopy.slides.length; i++) {
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      await shoot(tester, key, 'walk-${i + 1}');
    }
  });

  // The beats of page one, so the motion is looked at too.
  for (final (String tag, int ms) in <(String, int)>[
    ('welcome-1-head', 160),
    ('welcome-2a-rule-mid', 510),
    ('welcome-3-sub', 900),
  ]) {
    testWidgets(tag, (WidgetTester tester) async {
      final GlobalKey key = await pump(tester, WelcomePage(onStart: () {}));
      await tester.pump();
      await tester.pump(Duration(milliseconds: ms));
      await shoot(tester, key, tag);
    });
  }
}
