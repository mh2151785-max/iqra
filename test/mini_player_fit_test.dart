// The compact bar's content must fit inside the bar.
//
// The harness that came before this one asserted "one line" and "card height is
// at most its slot" - and the owner's phone clipped the reciter's name at the
// top and the surah line at the bottom anyway. Neither assertion could catch
// that: a text can be one line and still be painted outside its card, and a
// card can be short while its content is taller than it.
//
// So this measures the painted paragraph bounds against the card's bounds and
// asserts containment, at every scale, at his device width, inside the strip the
// bar actually lives in - with the strip's own turn buttons on either side.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/player_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

/// One measurement of the bar in its real slot.
class Fit {
  const Fit(this.scale, this.card, this.nameRect, this.subRect, this.overflow);
  final double scale;
  final Rect card;
  final Rect nameRect;
  final Rect subRect;

  /// How far the content reaches outside the card, in pixels, worst of the two
  /// lines. Zero or less means it is contained.
  final double overflow;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The name on his screenshot, which is the longest one we ship in the list.
  const String name = 'مشاري راشد العفاسي';

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<Fit> measure(WidgetTester tester, double scale) async {
    // His device: 390 dp wide.
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(id: 1, name: name, style: 'مرتل', base: 'x');
    a.surah = 24;
    a.surahName = 'النور';
    a.currentAyah = 25;
    a.timings = <AyahTiming>[const AyahTiming(25, 0, 30000)];
    a.debugSetPlaying(false);
    a.debugPosition(const Duration(milliseconds: 12000));

    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: Scaffold(
        body: Column(
          children: <Widget>[
            const Spacer(),
            // The strip exactly as the reader builds it: the two turn buttons
            // on either side and the bar between them, over a 64 dp floor.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s1, IqraSpace.s0, IqraSpace.s1, IqraSpace.s2h),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                          minWidth: IqraSpace.s9, minHeight: IqraSpace.s9),
                      onPressed: () {},
                      icon: const Icon(Icons.chevron_right),
                    ),
                    Expanded(child: MiniPlayer(onTap: () {})),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                          minWidth: IqraSpace.s9, minHeight: IqraSpace.s9),
                      onPressed: () {},
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 120));

    final Rect card = tester.getRect(find.byType(MiniPlayer));
    final Rect nameRect = tester.getRect(find.text(name));
    final Rect subRect = tester.getRect(find.textContaining('النور').last);
    final double overTop = card.top - nameRect.top;
    final double overBottom = subRect.bottom - card.bottom;
    final double overflow = overTop > overBottom ? overTop : overBottom;
    return Fit(scale, card, nameRect, subRect, overflow);
  }

  testWidgets('the bar contains its own text at every scale',
      (WidgetTester tester) async {
    for (final double scale in <double>[1.0, 1.3, 1.6, 2.0, 2.5, 3.0]) {
      final Fit f = await measure(tester, scale);
      // ignore: avoid_print
      print('FIT scale=${f.scale.toStringAsFixed(2)} '
          'card=${f.card.height.toStringAsFixed(1)}dp '
          'name=[${f.nameRect.top.toStringAsFixed(1)}..${f.nameRect.bottom.toStringAsFixed(1)}] '
          'sub=[${f.subRect.top.toStringAsFixed(1)}..${f.subRect.bottom.toStringAsFixed(1)}] '
          'overflow=${f.overflow.toStringAsFixed(2)}px');
      expect(f.overflow, lessThanOrEqualTo(0.5),
          reason: 'at scale $scale the text is painted '
              '${f.overflow.toStringAsFixed(1)} px outside the bar');
    }
  });
}
