// A launch is a launch, a resume is nothing, and the shade is not a launch.
//
// He closed the app on another tab and it came back there with no splash:
// «اخر تاب انا دوست عليها لما باجي افتح واخرج من التطبيق اجي افتحه تاني بيجربني
// عندها». Then the first fix replayed the splash on every resume, and pulling
// the notification shade down and back up replayed it - which is worse.
//
// The rule that satisfies both: a real departure reaches `paused` (another app,
// the home screen) and coming back from it is a fresh open - splash, then home.
// The shade, the switcher and a call banner only reach `inactive`, and coming
// back from those does nothing at all.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/splash_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // The walkthrough is behind him: these cases are about the gate, not the
    // first run.
    SharedPreferences.setMockInitialValues(<String, Object>{'welcomeSeen': true});
    await Settings.instance.init();
    RootShell.tab.value = 0;
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LaunchGate(app: Scaffold(body: Text('app'))),
    ));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  }

  testWidgets('a resume after a real departure opens like a launch',
      (WidgetTester tester) async {
    await open(tester);
    expect(find.byType(SplashPage), findsNothing,
        reason: 'the launch splash has finished');
    RootShell.tab.value = 3;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.byType(SplashPage), findsOneWidget,
        reason: 'coming back from another app is a fresh open: the splash');
    expect(RootShell.tab.value, 0, reason: 'and it lands on the main screen');

    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('a resume after the notification shade does nothing',
      (WidgetTester tester) async {
    await open(tester);
    RootShell.tab.value = 3;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.byType(SplashPage), findsNothing,
        reason: 'the shade is not a departure: no splash');
    expect(RootShell.tab.value, 3,
        reason: 'and the tab he was on is left alone');
  });

  testWidgets('one return replays the splash once', (WidgetTester tester) async {
    await open(tester);
    RootShell.tab.value = 2;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    // A second resumed in the same return - some devices send it - must not
    // restart the splash.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();

    expect(find.text('app'), findsOneWidget,
        reason: 'the splash played once and finished on time');
    expect(find.byType(SplashPage), findsNothing);
  });
}
