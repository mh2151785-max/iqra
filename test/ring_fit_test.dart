// The enlarged ring must not push the card over its own edge.
//
// The circle went from 100 to 130 dp on 27 December, with its count from 20 to
// 26 sp and «متبقية» from 11 to 13. The hero is a row of a text column and the
// ring, so a wider ring takes width from the longest text on the card - the
// prayer's name - in both languages and at every text scale a person can set.
// This holds it at the narrowest width the app supports and at the largest
// scale, in Arabic and in English, and fails on any overflow.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/widgets.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List iconBytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(
          Future<ByteData>.value(ByteData.view(iconBytes.buffer)));
    await icons.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  for (final String lang in <String>['ar', 'en']) {
    testWidgets('$lang: the hero fits at 320 with the largest text', (
      WidgetTester tester,
    ) async {
      Settings.instance.language = lang;
      for (final double width in <double>[320, 360, 390]) {
        for (final double scale in <double>[1.0, 1.3, 1.6, 2.0]) {
          await tester.pumpWidget(MaterialApp(
            theme: IqraTheme.light(tone: IqraPageTone.paper),
            builder: (BuildContext c, Widget? child) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                textScaler: TextScaler.linear(scale),
              ),
              child: Directionality(
                textDirection: Tr.dir,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: PrayerHero(
                    label: Tr.t('الصلاة القادمة'),
                    name: Tr.t('المغرب'),
                    timeText: '٥:٠٢ م',
                    ringText: '١:١٠',
                    progress: 0.62,
                  ),
                ),
              ),
            ),
          ));
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.takeException(), isNull,
              reason: '$lang at $width dp, scale $scale');
          // The ring is the size it says it is, whatever the text does.
          final Size hero = tester.getSize(find.byType(PrayerHero));
          expect(hero.height, greaterThanOrEqualTo(RingMetrics.current.diameter),
              reason: 'the ring must fit inside the card at $width dp');
        }
      }
      Settings.instance.language = 'ar';
    });
  }
}
