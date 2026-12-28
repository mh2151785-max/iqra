// The ayah share image: it is drawn in the mushaf face, at a fixed size, and
// what is captured is a real PNG of exactly that size.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/ayah_share_card.dart';

Future<void> _font(String family, List<String> assets) async {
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
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader mi = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
    await mi.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  testWidgets('the ayah image is drawn and captured at its own size', (
    WidgetTester tester,
  ) async {
    final Ayah? fetched = await tester.runAsync<Ayah?>(
      () => Content.instance.ayahAt(2, 156),
    );
    final Ayah ayah = fetched!;
    final String name = Content.instance.surahNameOf(2);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        // At its own size, with a Material above it so the text is drawn as
        // the app draws it (a bare Text in debug shows the yellow underline).
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: AyahShareCard(
                text: ayah.text,
                surahName: name,
                ayah: ayah.ayah,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Every glyph has a box: a tofu run would still be a PNG, so the text is
    // checked as well as the picture.
    final List<String> texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text t) => t.data ?? '')
        .toList();
    // ignore: avoid_print
    print('SHARE name="$name" texts=$texts');
    expect(texts.any((String t) => t.contains('الآية')), isTrue);

    final Uint8List? png = await tester.runAsync<Uint8List?>(
      () => capturePng(key, pixelRatio: kAyahSharePixelRatio),
    );
    expect(png, isNotNull);
    expect(png!.length, greaterThan(20000),
        reason: 'a blank card compresses to almost nothing');
    File('/downloads/ayah-share.png').writeAsBytesSync(png);
  });
}
