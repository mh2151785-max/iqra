// The reader's chrome, proven: one tap toggles both bars, the page does not
// move, and a swipe or a long press never toggles anything.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/reader_chrome.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Widget _app(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
  });

  /// A stand-in for the mushaf page: a fixed-size block whose bounds we measure.
  Widget page() => Center(
        child: Container(
          key: const ValueKey<String>('page-body'),
          width: 300,
          height: 420,
          color: const Color(0xFFFBF7EE),
          alignment: Alignment.center,
          child: const Text('نص الصفحة',
              style: TextStyle(fontFamily: 'UthmanicHafs', fontSize: 28)),
        ),
      );

  Widget chrome({bool initiallyVisible = false}) => ReaderChrome(
        initiallyVisible: initiallyVisible,
        scrimTop: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFF4EFE3), Color(0x00F4EFE3)],
        ),
        scrimBottom: const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[Color(0xFFF4EFE3), Color(0x00F4EFE3)],
        ),
        top: Container(
          height: 56,
          key: const ValueKey<String>('top-bar'),
          alignment: Alignment.center,
          child: const Text('الشريط العلوي'),
        ),
        bottom: Container(
          height: 64,
          key: const ValueKey<String>('bottom-bar'),
          alignment: Alignment.center,
          child: const Text('الشريط السفلي'),
        ),
        child: page(),
      );

  testWidgets('both bars start hidden and one tap shows both', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(chrome()));
    await tester.pumpAndSettle();

    final Finder top = find.byKey(const ValueKey<String>('top-bar'));
    final Finder bottom = find.byKey(const ValueKey<String>('bottom-bar'));
    expect(top, findsOneWidget);
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: top, matching: find.byType(IgnorePointer)).first).ignoring, isTrue,
        reason: 'the top bar starts hidden and untouchable');
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: bottom, matching: find.byType(IgnorePointer)).first).ignoring, isTrue,
        reason: 'the bottom bar starts hidden and untouchable');

    final Rect pageBefore = tester.getRect(find.byKey(const ValueKey<String>('page-body')));

    await tester.tap(find.byType(ReaderChrome));
    await tester.pumpAndSettle();
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: top, matching: find.byType(IgnorePointer)).first).ignoring, isFalse);
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: bottom, matching: find.byType(IgnorePointer)).first).ignoring, isFalse);
    final Rect pageAfter = tester.getRect(find.byKey(const ValueKey<String>('page-body')));
    // ignore: avoid_print
    print('CHROME page before=$pageBefore after=$pageAfter');
    expect(pageAfter, pageBefore,
        reason: 'the page must keep exactly the same bounds when the bars appear');

    await tester.tap(find.byType(ReaderChrome));
    await tester.pumpAndSettle();
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: top, matching: find.byType(IgnorePointer)).first).ignoring, isTrue,
        reason: 'a second tap hides both again');
  });

  testWidgets('a swipe does not toggle the bars', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(chrome()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ReaderChrome), const Offset(-160, 0));
    await tester.pumpAndSettle();
    final Finder top = find.byKey(const ValueKey<String>('top-bar'));
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: top, matching: find.byType(IgnorePointer)).first).ignoring, isTrue,
        reason: 'a swipe is the page turning, not the chrome');
  });

  testWidgets('a long press does not toggle the bars', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(chrome()));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(ReaderChrome));
    await tester.pumpAndSettle();
    final Finder top = find.byKey(const ValueKey<String>('top-bar'));
    expect(tester.widget<IgnorePointer>(find.ancestor(
            of: top, matching: find.byType(IgnorePointer)).first).ignoring, isTrue,
        reason: 'a long press selects a verse, it does not toggle the chrome');
  });

  testWidgets('both states, captured', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(_app(RepaintBoundary(key: key, child: chrome())));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chrome-hidden.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.tap(find.byType(ReaderChrome));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chrome-shown.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
