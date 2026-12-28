// A frame of the bar with the longest reciter name, at his device widths, so
// the name can be read rather than measured.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  testWidgets('frame of the bar at 360 and 390', (WidgetTester tester) async {
    for (final double width in <double>[360, 390]) {
      tester.view.physicalSize = Size(width * 2, 844 * 2);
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

      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        theme: IqraTheme.light(),
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: key,
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        IqraSpace.s1, IqraSpace.s0, IqraSpace.s1, IqraSpace.s2h),
                    child: Row(children: <Widget>[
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
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? bytes =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/name-${width.toInt()}.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      expect(File('/tmp/name-${width.toInt()}.png').existsSync(), isTrue);
    }
  });
}
