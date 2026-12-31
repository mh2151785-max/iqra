// The adhan preview button reflects its state.
//
// He played a preview on his phone and every one of the four buttons stayed a
// play triangle, including the one playing, so nothing on the screen said which
// recording was running or that a stop existed. The state was right and the
// card never heard about it: it listened to Settings, and the preview lives in
// the notifications service. These are assertions on state, not on pixels.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/ui/prayer_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  bool playing = false;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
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

  setUp(() {
    playing = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.iqra/notifications'),
            (MethodCall call) async {
      switch (call.method) {
        case 'previewAdhan':
          playing = true;
          return null;
        case 'stopAdhan':
          playing = false;
          return null;
        case 'adhanPlaying':
          return playing;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.iqra/notifications'), null);
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 900 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(
        body: SingleChildScrollView(child: AdhanSoundsCard()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('the playing row shows stop, the others show play',
      (WidgetTester tester) async {
    await open(tester);
    expect(find.byIcon(Icons.stop_circle_outlined), findsNothing);

    await tester.tap(find.byTooltip('اسمع').at(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.stop_circle_outlined), findsOneWidget,
        reason: 'the preview that is playing must offer a stop');
    expect(find.byTooltip('إيقاف'), findsOneWidget);
    expect(find.byTooltip('اسمع'),
        findsNWidgets(AdhanSoundsCard.bundledRecordings - 1),
        reason: 'every row that is not playing offers play');

    // Starting the second one stops the first: one stop, on row two.
    await tester.tap(find.byTooltip('اسمع').at(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.stop_circle_outlined), findsOneWidget);
    expect(
        find.ancestor(
            of: find.byIcon(Icons.stop_circle_outlined),
            matching: find.byType(InkWell)),
        findsWidgets);

    // Let the clip finish: the service polls the platform, hears nothing
    // playing, and the row goes back to play without a second tap.
    playing = false;
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.stop_circle_outlined), findsNothing,
        reason: 'a finished preview must not leave a stop button behind');
    // Four recordings, so four play buttons: the card holds four rows (the
    // same count the first assertion in this test works from - one playing
    // leaves three). The five written here was arithmetic the widget cannot
    // produce, and it failed on a state that had in fact cleared.
    expect(find.byTooltip('اسمع'),
        findsNWidgets(AdhanSoundsCard.bundledRecordings),
        reason: 'every row offers play again');
  });
}
