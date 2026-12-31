// The compass runs only while the qibla screen is the one he is looking at.
//
// It used to run from the moment the screen opened until it was disposed, and
// nothing tied it to being seen: he was reading the mushaf, moved the phone, and
// found the qibla needle had followed him - «فبعرف ان القبلة شغالة في الخلفية،
// وده مش صح» (31 December). A magnetometer left on is battery and CPU on every
// screen, so these cases count the platform's own subscriptions and cancels
// across a screen pushed over it, the app going to the background, and the screen
// being left.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/entries.dart';
import 'package:iqra/ui/prayer_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('app.iqra/notifications');

  int starts = 0;
  int stops = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    starts = 0;
    stops = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'headingStart':
          starts++;
          return null;
        case 'headingStop':
          stops++;
          return null;
        case 'heading':
          // No sample, so the dial holds its "no direction yet" state and the
          // poll costs nothing but the call.
          return <String, Object>{
            'azimuth': -1.0,
            'accuracy': 3,
            'has': true,
          };
        case 'declination':
          return 4.5;
        case 'appVersion':
          return <String, String>{'name': '1.3.39', 'code': '53'};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('the compass lives exactly as long as the screen is visible',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: <NavigatorObserver>[PlaceRoutes.root],
      home: const QiblaPage(),
    ));
    await tester.pump();
    expect(starts, 1, reason: 'opened: one subscription');
    expect(stops, 0);

    // A screen pushed over it. The mushaf reader does exactly this: it is
    // pushed on the root navigator, above the whole shell.
    final NavigatorState nav =
        tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('reader')))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(stops, 1, reason: 'covered by the reader: the sensor stops');
    expect(starts, stops, reason: 'nothing is left subscribed behind it');

    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(starts, 2, reason: 'back on top: it starts again');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(stops, 2, reason: 'the app went to the background: it stops');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(starts, 3, reason: 'the app came back to the screen: it starts');

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(starts, stops,
        reason: 'the screen is gone and nothing is subscribed any more');
  });
}
