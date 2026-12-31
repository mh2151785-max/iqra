// The two things he asked for on 26 December: a tick that reaches the platform
// vibrator, and a tasbih reset that does not ask permission.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/haptics.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/adhkar_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('app.iqra/notifications');

  test('the tick reaches the platform vibrator, not only the framework', () async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    await hapticTick();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'vibrate');
    expect(calls.single.arguments, <String, int>{'ms': 30});

    await hapticTick(ms: 40);
    expect(calls.last.arguments, <String, int>{'ms': 40});
  });

  test('a platform that refuses the channel does not throw', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      throw PlatformException(code: 'unavailable');
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await expectLater(hapticTick(), completes);
  });

  testWidgets('reset zeroes the count on one tap, with no dialog',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'tasbihCount': 27,
      'tasbihTarget': 33,
    });
    await Settings.instance.init();
    expect(Settings.instance.tasbihCount, 27);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const TasbihPage(),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    // The reset control is the refresh icon in the app bar.
    final Finder reset = find.byIcon(Icons.refresh);
    expect(reset, findsOneWidget);
    await tester.tap(reset);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AlertDialog), findsNothing,
        reason: 'the reset must not ask for confirmation');
    expect(Settings.instance.tasbihCount, 0,
        reason: 'one tap resets the count');
    // And the screen agrees with the stored value. At zero the disc says what
    // to do rather than drawing a lone ٠, which in Arabic is a dot and reads as
    // a rendering fault - so the agreement is: no number left, and the hint back.
    expect(find.text('اضغط للعدّ'), findsWidgets,
        reason: 'a reset returns the disc to its hint');
    expect(find.text('٠'), findsNothing,
        reason: 'and leaves no stale count behind');
  });
}
