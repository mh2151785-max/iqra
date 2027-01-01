// The first launch asks which language to read in, and asks once.
//
// It comes before the walkthrough because the walkthrough has words in it. The
// answer is the app's: the row is the control, one tap turns the chrome and its
// direction into that language, and the button under it is already speaking it.
// An upgrade, a stored language or a restored backup is not a first launch.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/launch_state.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/language_page.dart';
import 'package:iqra/ui/splash_page.dart';
import 'package:iqra/ui/welcome_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LaunchGate(app: Scaffold(body: Text('app'))),
    ));
    // The launch screen holds for its own duration, then hands over.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    LaunchState.taskRemoved = false;
  });

  testWidgets('a first launch asks the language before the walkthrough',
      (WidgetTester tester) async {
    await launch(tester);
    expect(find.byType(LanguagePage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing,
        reason: 'the walkthrough waits for the answer');
    expect(find.text('app'), findsNothing);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('Arabic is the answer the screen shows before anyone answers',
      (WidgetTester tester) async {
    await launch(tester);
    expect(Settings.instance.language, 'ar');
    expect(find.text('بأي لغة تقرأ؟'), findsOneWidget,
        reason: 'the question is asked in the language the app would use');
    expect(find.text('متابعة'), findsOneWidget);
  });

  testWidgets('one tap on English turns the screen English, and it says so',
      (WidgetTester tester) async {
    await launch(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(Settings.instance.language, 'en');
    expect(find.text('Which language do you read in?'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget,
        reason: 'the button answers in the language that was just chosen');
  });

  testWidgets('the answer is written, and the walkthrough follows in it',
      (WidgetTester tester) async {
    await launch(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(Settings.instance.languageChosen, isTrue,
        reason: 'asked once means once');
    expect(find.byType(LanguagePage), findsNothing);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(Settings.instance.welcomeSeen, isTrue);
  });

  testWidgets('an upgrade is never a first launch', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'welcomeSeen': true});
    await Settings.instance.init();
    await launch(tester);
    expect(find.byType(LanguagePage), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('a phone that already stored a language is not asked',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'language': 'en'});
    await Settings.instance.init();
    await launch(tester);
    expect(find.byType(LanguagePage), findsNothing,
        reason: 'a restored backup keeps the language it was made in');
    expect(find.byType(WelcomePage), findsOneWidget,
        reason: 'but the walkthrough has not been seen on this phone');
  });
}
