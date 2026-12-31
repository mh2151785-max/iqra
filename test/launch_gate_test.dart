// How the app opens, in the owner's words on 31 December:
//
// «لو هو في الخلفية ما يفتحش السبلاش، يفتح آخر حاجة أنا كنت موجود فيها. لكن لو أنا
// شلته من الخلفية طبيعي إن هو يبدأ من أول وجديد — يفتح السبلاش أول مرة بعد كده
// يفتح على الرئيسية. لكن لو أنا حطيته في الخلفية يحفظ أنا واقف فين».
//
// So: a task taken out of the recents opens with the launch screen and lands on
// the main tab; a launch that only followed a backgrounded app shows no launch
// screen and comes back to the tab he left. The platform answers the question
// (TaskRemoval), and the gate reads the answer once and clears it, so one
// removal is one launch screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/launch_state.dart';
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
    LaunchState.taskRemoved = false;
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LaunchGate(app: Scaffold(body: Text('app'))),
    ));
    await tester.pump();
  }

  testWidgets('a task taken out of the recents opens with the launch screen, then home',
      (WidgetTester tester) async {
    RootShell.tab.value = 3;
    LaunchState.taskRemoved = true;

    await launch(tester);
    expect(find.byType(SplashPage), findsOneWidget,
        reason: 'a removed task starts from the beginning: the launch screen');
    expect(RootShell.tab.value, 0,
        reason: 'and the main tab, not the one he was last on');

    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.byType(SplashPage), findsNothing,
        reason: 'the launch screen hands over');
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('a launch after a backgrounded app comes back where he was',
      (WidgetTester tester) async {
    await Settings.instance.setLastTab(3);

    await launch(tester);
    expect(find.byType(SplashPage), findsNothing,
        reason: 'it was only in the background: no launch screen');
    expect(find.text('app'), findsOneWidget);
    expect(RootShell.tab.value, 3, reason: 'the tab he left');
    expect(Settings.instance.lastTab, 3,
        reason: 'and what was open inside it restores from settings, untouched');
  });

  testWidgets('one removal is one launch screen', (WidgetTester tester) async {
    LaunchState.taskRemoved = true;
    await launch(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('app'), findsOneWidget);
    expect(LaunchState.taskRemoved, isFalse,
        reason: 'the answer is taken as it is read, not left for the next start');

    // A second start in the same process - the system rebuilt the activity -
    // must not replay the launch screen for the same removal.
    await tester.pumpWidget(const SizedBox());
    await launch(tester);
    expect(find.byType(SplashPage), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });
}
