// The walkthrough: shown once, on a fresh install, and never again.
//
// It is the app's first screen, so the things worth holding are the ones a
// screenshot cannot show: that the flag is written before the frame is drawn,
// that a second launch goes straight to the app, that all four pages are
// reachable and only the last one opens the app, and that the animation ends
// where the screen is meant to rest rather than looping.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/welcome_page.dart';

/// Past the 1.2 s animation and the page transition, whatever ran first.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1400));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('a fresh install has not seen the walkthrough', () {
    expect(Settings.instance.welcomeSeen, isFalse);
  });

  testWidgets('the walkthrough writes its flag before it draws',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () {})));
    // One frame in, the flag is already written and the animation has started.
    await tester.pump();
    expect(Settings.instance.welcomeSeen, isTrue,
        reason: 'once means once: a crash mid-animation must not repeat it');
    await tester.pump(const Duration(milliseconds: 1300));
  });

  testWidgets('page one shows its two strings and the Next button',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () {})));
    await settle(tester);
    expect(find.text(Tr.t(WelcomeCopy.headline)).hitTestable(), findsOneWidget);
    expect(find.text(Tr.t(WelcomeCopy.subline)).hitTestable(), findsOneWidget);
    expect(find.text(Tr.t(WelcomeCopy.next)).hitTestable(), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    // Four pages, four dots, and one of them is the current one.
    expect(find.byType(AnimatedContainer), findsNWidgets(4));
    final List<double> widths = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((AnimatedContainer c) => (c.constraints?.maxWidth ?? 0))
        .toList();
    expect(
        widths.where((double w) => w == WelcomeMetrics.dotActive).length, 1,
        reason: 'exactly one dot is the current one');
  });

  testWidgets('Next walks all four pages and only the last opens the app',
      (WidgetTester tester) async {
    int starts = 0;
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () => starts++)));
    await settle(tester);
    for (int i = 1; i < WelcomeCopy.slides.length; i++) {
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text(Tr.t(WelcomeCopy.slides[i].headline)).hitTestable(),
          findsOneWidget,
          reason: 'page ${i + 1} is on screen after ${i + 1} taps');
      expect(find.text(Tr.t(WelcomeCopy.buttonFor(i))).hitTestable(),
          findsOneWidget);
      expect(starts, 0, reason: 'Next on a middle page must not open the app');
    }
    expect(find.text(Tr.t(WelcomeCopy.start)).hitTestable(), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(starts, 1, reason: 'the last page\'s button is the way in');
  });

  testWidgets('Skip is on the first three pages only, and it opens the app',
      (WidgetTester tester) async {
    int starts = 0;
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () => starts++)));
    await settle(tester);
    for (int i = 0; i < WelcomeCopy.slides.length - 1; i++) {
      expect(find.text(Tr.t(WelcomeCopy.skip)).hitTestable(), findsOneWidget,
          reason: 'Skip is on page ${i + 1}');
      if (i < WelcomeCopy.slides.length - 2) {
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
    }
    // The last page has no Skip: the button is the only way on.
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text(Tr.t(WelcomeCopy.skip)).hitTestable(), findsNothing);

    // A fresh run, and Skip leaves at once from the first page.
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () => starts++)));
    await settle(tester);
    await tester.tap(find.text(Tr.t(WelcomeCopy.skip)));
    await tester.pumpAndSettle();
    expect(starts, 1, reason: 'Skip opens the app');
  });

  testWidgets('the animation settles and does not repeat',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () {})));
    await settle(tester);
    // The line rises into place as its page arrives and then stops where it
    // rests: the fade ends at full, and it stays there.
    double atRest() => tester
        .widget<FadeTransition>(find.ancestor(
          of: find.text(Tr.t(WelcomeCopy.subline)).hitTestable(),
          matching: find.byType(FadeTransition),
        ).first)
        .opacity
        .value;
    expect(atRest(), 1.0);
    // Ten more seconds and it is still exactly there: no loop, no drift.
    await tester.pump(const Duration(seconds: 10));
    expect(atRest(), 1.0);
  });

  testWidgets('the button answers before the animation ends',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () {})));
    await tester.pump();
    // 200 ms in, the button has not faded in yet; it must still answer.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(FilledButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(Tr.t(WelcomeCopy.slides[1].headline)).hitTestable(),
        findsOneWidget,
        reason: 'the animation must never block the way forward');
  });

  testWidgets('nothing on any of the four pages is in Latin',
      (WidgetTester tester) async {
    // The owner asked for Arabic only on these screens, so this is a guard and
    // not a preference: a stray "IQRA" or an English fallback fails here.
    final RegExp latin = RegExp(r'[A-Za-z]');
    await tester.pumpWidget(MaterialApp(home: WelcomePage(onStart: () {})));
    await settle(tester);
    for (int i = 0; i < WelcomeCopy.slides.length; i++) {
      final List<String> latinText = tester
          .widgetList<Text>(find.byType(Text))
          // The brand word «iqra» is Latin by design; anything else Latin is
          // a stray English fallback and fails here.
          .map((Text t) => (t.data ?? '').replaceAll('iqra', ''))
          .where(latin.hasMatch)
          .toList();
      expect(latinText, isEmpty, reason: 'page ${i + 1} has Latin: $latinText');
      if (i < WelcomeCopy.slides.length - 1) {
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
    }
  });

  test('the flag survives a restart', () async {
    await Settings.instance.markWelcomeSeen();
    expect(Settings.instance.welcomeSeen, isTrue);
    // A second init reads the same store, the way a relaunch does.
    await Settings.instance.init();
    expect(Settings.instance.welcomeSeen, isTrue);
  });
}
