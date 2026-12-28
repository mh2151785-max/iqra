// The open-source licences screen, rendered at 1:1, with the registry filled
// the way the release build fills it.
//
// NOTICES.Z is assembled by the build, not by a test, so a widget test's
// registry is empty by default. This harness reads the same licence files the
// build collects - the packages' own LICENSE files in the pub cache - and
// registers them under their package names, so the frame shows the screen with
// real licence text rather than a placeholder.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/licenses_page.dart';

const String _out = '/downloads';
const bool _dark = bool.fromEnvironment('DARK');
const String _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

/// One package's real licence file, registered as Flutter registers it.
void _register(String dir, List<String> packages) {
  final Directory d = Directory('$_pub/$dir');
  final List<FileSystemEntity> files = d.listSync();
  File? licence;
  for (final FileSystemEntity f in files) {
    final String name = f.path.split('/').last.toUpperCase();
    if (f is File && (name == 'LICENSE' || name.startsWith('LICENSE'))) {
      licence = f;
      break;
    }
  }
  if (licence == null) return;
  final String text = licence.readAsStringSync();
  // One entry per package, as the build's NOTICES.Z produces: many
  // paragraphs inside one entry, not one entry per paragraph.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(packages, text.trim());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('IBMPlexSansArabic', <String>[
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
    Directory(_out).createSync(recursive: true);
    _register('adhan-2.0.0+1', <String>['adhan']);
    _register('just_audio-0.10.6', <String>['just_audio']);
    _register('audio_service-0.18.19', <String>['audio_service']);
    _register('sqflite-2.4.8', <String>['sqflite']);
  });

  testWidgets('licences screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 6.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: const Material(child: LicencesPage()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${_dark ? 'licences-dark' : 'licences'}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FRAME $_out/${_dark ? 'licences-dark' : 'licences'}.png');

    // One package opened, so the frame shows the licence text itself and not
    // only the list of names.
    await tester.tap(find.text('adhan').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${_dark ? 'licences-open-dark' : 'licences-open'}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FRAME $_out/${_dark ? 'licences-open-dark' : 'licences-open'}.png');
  });
}
