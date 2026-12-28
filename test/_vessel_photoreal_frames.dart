// The vessel as a pre-rendered photoreal still, shown two ways: on its own at
// 1:1, and inside the real card at the card's own size. Nothing here is drawn
// by Flutter - the still comes from the offline renderer in render/vessel.py.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

const int _count = 13;
const int _target = 33;
const String _ui = 'IBMPlexSansArabic';

String _ar(int n) {
  final String d = n.toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < d.length; i++) {
    b.writeCharCode(0x0660 + (d.codeUnitAt(i) - 0x30));
  }
  return b.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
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
    PrayerService.clock = () => DateTime(2026, 12, 26, 23, 21);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 23, 21));
    PrayerService.instance.compute();
  });

  ui.Image? still;
  ui.Image? feathered;

  Future<ui.Image> decode(String path) async {
    final Uint8List bytes = File(path).readAsBytesSync();
    final ui.Codec codec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo f = await codec.getNextFrame();
    return f.image;
  }

  setUp(() async {
    still = await decode('/downloads/vessel-v7-720.png');
    feathered = await decode('/downloads/vessel-v7-720.png');
  });

  Future<void> frame(
    WidgetTester tester,
    String name,
    Widget Function(BuildContext) build,
  ) async {
    tester.view.physicalSize = const Size(1080, 1560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    final ThemeData theme = IqraTheme.dark();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (BuildContext c, Widget? w) => RepaintBoundary(
        key: key,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(
            padding: const EdgeInsets.only(top: 24),
            viewPadding: const EdgeInsets.only(top: 24),
            textScaler: TextScaler.noScaling,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            children: <Widget>[const SizedBox(height: 14), Builder(builder: build)],
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Widget card(BuildContext c, Widget child, {double height = 300}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.heroFill,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
      ),
      child: child,
    );
  }

  Widget caption(BuildContext c, String label, String title, String note) {
    final TextTheme t = Theme.of(c).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: IqraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label,
              style: t.labelMedium?.copyWith(
                  color: p.accent, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(title, style: t.titleSmall?.copyWith(color: p.heroInk)),
          const SizedBox(height: 2),
          Text(note,
              style: t.bodySmall?.copyWith(color: p.heroMuted, height: 1.5)),
        ],
      ),
    );
  }

  Widget count(BuildContext c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(_ar(_count),
            style: TextStyle(
                fontFamily: _ui,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: IqraPageColors.goldNight)),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text('من ${_ar(_target)}',
              style: TextStyle(
                  fontFamily: _ui, fontSize: 11, color: p.heroMuted)),
        ),
      ],
    );
  }

  testWidgets('the still, 1:1', (WidgetTester tester) async {
    await frame(tester, 'vessel-photoreal', (BuildContext c) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(IqraRadius.rLg),
            child: RawImage(image: still, width: 320, height: 320),
          ),
          caption(
            c,
            'الطريقة ١',
            'حالة مصوّرة مسبقاً',
            'الوعاء والحبات مصوّران خارج التطبيق: زجاج حقيقي ينكسر عليه الضوء، '
            'وحبات لها ظلّ على القاع. التطبيق يعرض صورة، لا يرسم شيئاً.',
          ),
        ],
      );
    });
  });

  testWidgets('the still inside the card', (WidgetTester tester) async {
    await frame(tester, 'vessel-in-card', (BuildContext c) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            ClipRRect(
              borderRadius: BorderRadius.circular(IqraRadius.rLg),
              child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: Center(
                    child: RawImage(image: feathered, width: 270, height: 270),
                  ),
                ),
                Positioned(
                  right: 20,
                  bottom: 18,
                  child: count(c),
                ),
              ],
              ),
            ),
          ),
          caption(
            c,
            'في البطاقة',
            'بالقياس الحقيقي',
            'الصورة داخل البطاقة بحجمها الفعلي، بلا أي رسم من Flutter فوقها.',
          ),
        ],
      );
    });
  });
}
