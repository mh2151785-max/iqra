// The bar's position line: the surah and the verse the voice is on.
//
// The owner's rule on 30 December is that the line must not move when its
// content changes: a verse number going from one digit to three, or a surah
// name from short to long, may not shift anything on the line. So the verse
// sits in a fixed-width slot at the line's end and the name takes what is left.
// These tests measure the drawn geometry from the widget tree - the app's own
// rule for measurement - and pin both edges across the four cases.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/player_page.dart';

class Line {
  const Line(this.nameRight, this.ayahLeft, this.ayahRight, this.text);
  final double nameRight;
  final double ayahLeft;
  final double ayahRight;
  final String text;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader l = FontLoader('IBMPlexSansArabic');
    for (final String a in <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]) {
      l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
    }
    await l.load();
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<Line> measure(WidgetTester tester, String surah, int ayah) async {
    tester.view.physicalSize = const Size(390 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(id: 1, name: 'قارئ', style: 'مرتل', base: 't');
    a.surah = 3;
    a.surahName = surah;
    a.currentAyah = ayah;
    a.timings = <AyahTiming>[AyahTiming(ayah, 0, 4000)];
    a.debugSetPlaying(true);
    a.debugPosition(const Duration(milliseconds: 1000));
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: MiniPlayer(onTap: () {}),
          ),
        ),
      ),
    ));
    await tester.pump();
    final Rect name =
        tester.getRect(find.byKey(const ValueKey<String>('recitationPositionName')));
    final Rect slot =
        tester.getRect(find.byKey(const ValueKey<String>('recitationPositionAyah')));
    final Text t = tester.widget<Text>(find.descendant(
        of: find.byKey(const ValueKey<String>('recitationPositionAyah')),
        matching: find.byType(Text)));
    return Line(name.right, slot.left, slot.right, t.data ?? '');
  }

  testWidgets('the verse slot and the name edge hold still across the four cases',
      (WidgetTester tester) async {
    final Line shortName = await measure(tester, 'ق', 1);
    final Line longName = await measure(tester, 'الممتحنة', 1);
    final Line twoDigits = await measure(tester, 'آل عمران', 12);
    final Line threeDigits = await measure(tester, 'آل عمران', 123);
    // ignore: avoid_print
    print('MEASURED short=${shortName.nameRight}/${shortName.ayahLeft} '
        'long=${longName.nameRight}/${longName.ayahLeft} '
        'two=${twoDigits.nameRight}/${twoDigits.ayahLeft} '
        'three=${threeDigits.nameRight}/${threeDigits.ayahLeft}');
    // The verse slot's two edges are the same in every case.
    expect(longName.ayahLeft, closeTo(shortName.ayahLeft, 0.01));
    expect(twoDigits.ayahLeft, closeTo(shortName.ayahLeft, 0.01));
    expect(threeDigits.ayahLeft, closeTo(shortName.ayahLeft, 0.01));
    // And so is the name's right edge: the line starts where it started.
    expect(longName.nameRight, closeTo(shortName.nameRight, 0.01));
    expect(twoDigits.nameRight, closeTo(shortName.nameRight, 0.01));
    expect(threeDigits.nameRight, closeTo(shortName.nameRight, 0.01));
    // The number itself is Arabic-Indic, and the word before it is the app's.
    expect(twoDigits.text, contains('١٢'));
    expect(threeDigits.text, contains('١٢٣'));
  });
}
