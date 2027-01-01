// «اهتزاز / صامت» on the counter, and the honest report when the phone cannot
// do it. His words, 1 January: «والمسبحه في اختيارين صامت واهتزاز فا مش الطبيعي
// انه يكون اهتزاز وميهزش» - the choice stays, and the screen says why nothing
// was felt when the phone is the reason.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/adhkar_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('app.iqra/notifications');

  Future<void> pumpTasbih(WidgetTester tester,
      {required bool hasVibrator, required bool blocked}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      if (call.method == 'hapticsState') {
        return <String, Object?>{'has': hasVibrator, 'silent': blocked};
      }
      if (call.method == 'hapticsBlocked') return blocked;
      if (call.method == 'vibrate') return 'ok';
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) =>
          Directionality(textDirection: TextDirection.rtl, child: w!),
      home: const TasbihPage(),
    ));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the two choices are اهتزاز and صامت', (WidgetTester tester) async {
    await pumpTasbih(tester, hasVibrator: true, blocked: false);
    expect(find.text('اهتزاز'), findsWidgets,
        reason: 'the choice is named with the word that means it');
    expect(find.text('صامت'), findsWidgets);
    expect(find.text('هزاز'), findsNothing,
        reason: '«هزاز» was the wrong word and he named it');
  });

  testWidgets('a phone with no vibrator says so instead of staying quiet',
      (WidgetTester tester) async {
    await pumpTasbih(tester, hasVibrator: false, blocked: false);
    expect(find.textContaining('لا يهتز'), findsOneWidget,
        reason: 'choosing اهتزاز and feeling nothing is the absurdity he named');
  });

  testWidgets('a silenced system is named as the system, not as the app',
      (WidgetTester tester) async {
    await pumpTasbih(tester, hasVibrator: true, blocked: true);
    expect(find.textContaining('إعدادات النظام'), findsOneWidget);
  });

  testWidgets('choosing صامت removes the explanation', (WidgetTester tester) async {
    await pumpTasbih(tester, hasVibrator: false, blocked: false);
    await tester.tap(find.text('صامت'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('لا يهتز'), findsNothing,
        reason: 'a man who chose silence is not told his phone is at fault');
  });

  test('no visible string still says «هزاز»', () {
    // His words, 1 January: «المفروض اصلا تغير اسمها من هزاز لاسم صحيح في اللغه
    // العربيه». The word is wrong for the control, so it may survive only in a
    // comment that quotes him - never in a string the screen draws.
    final List<String> offenders = <String>[];
    for (final FileSystemEntity e
        in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final List<String> lines = e.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String line = lines[i];
        if (!line.contains('هزاز')) continue;
        final String trimmed = line.trimLeft();
        if (trimmed.startsWith('//')) continue;
        // A line that names the right word too is describing the rename - the
        // release note does exactly that - and is not the control's label.
        if (line.contains('اهتزاز')) continue;
        offenders.add('${e.path}:${i + 1}: $trimmed');
      }
    }
    expect(offenders, isEmpty,
        reason: 'the control is «اهتزاز» everywhere it is drawn');
  });
}
