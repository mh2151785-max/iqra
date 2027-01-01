// The launch screen: its words, its sequence, and the gate that shows it first.
//
// What is worth holding here is not how it looks - a frame does that - but that
// the verse is the scripture's own string, that the word is set in the face
// one letter at a time and still reads as the word, that reduced motion lands on
// the finished screen, and that the gate hands over on the sequence's own
// length.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/data/content.dart';

import 'package:iqra/core/launch_state.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/language_page.dart';
import 'package:iqra/ui/splash_page.dart';
import 'package:iqra/ui/welcome_page.dart';

Color _ground(WidgetTester tester) {
  final Scaffold s = tester.widget<Scaffold>(find.byType(Scaffold).first);
  return s.backgroundColor!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    // A cold start is a start from nothing, which is what the platform reports
    // for one: the launch screen belongs to that, not to a return from the
    // background. The gate's own test holds the other side.
    LaunchState.taskRemoved = false;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await Content.instance.init();
    // The launch screen's verse is read from the mushaf database before the
    // first frame, so the test reads it the same way rather than expecting a
    // string written into the screen.
    await SplashStyle.loadVerse();
  });

  testWidgets('the navy variant is navy, with the name and the opening verse',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    await tester.pump();
    expect(_ground(tester), IqraLightColors.ink);
    expect(find.text(SplashStyle.verse!), findsOneWidget);
    // The mark is two files now - the arch and the dot that is set into it - so
    // the dot can arrive on its own.
    expect(find.byType(Image), findsNWidgets(2));
    // The word is one Text per letter, laid out in order: joined back together
    // they are the name, which is what the screen actually says.
    final List<String> letters = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text t) => t.data ?? '')
        .where((String d) => d.length == 1)
        .toList();
    expect(letters.join(), SplashStyle.name);
  });

  testWidgets('the paper variant is the app canvas, not the navy',
      (WidgetTester tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: SplashPage(variant: SplashVariant.paper)));
    await tester.pump();
    expect(_ground(tester), IqraLightColors.bg);
    expect(find.text(SplashStyle.name), findsOneWidget);
    expect(find.text(SplashStyle.verse!), findsOneWidget);
  });

  double _verseOpacity(WidgetTester tester) => tester
      .widget<Opacity>(find
          .ancestor(
            of: find.text(SplashStyle.verse!),
            matching: find.byType(Opacity),
          )
          .first)
      .opacity;

  testWidgets('the sequence starts empty and ends finished',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    await tester.pump();
    // First frame: the ground is there, the light is not, and nothing but the
    // navy has been drawn yet.
    expect(_verseOpacity(tester), 0,
        reason: 'the verse is the last stage, not the first frame');
    expect(tester.binding.hasScheduledFrame, isTrue,
        reason: 'the sequence is running');

    // Just past the verse's stage: everything is in place. The 16 ms is the
    // frame that carries the clock past its own end - a zero-length pump leaves
    // the ticker at exactly [SplashStyle.total] with the sequence still running.
    await tester.pump(SplashStyle.total);
    await tester.pump(const Duration(milliseconds: 16));
    expect(_verseOpacity(tester), 1);
    expect(tester.binding.hasScheduledFrame, isFalse,
        reason: 'the sequence stops when it is done, it does not idle');
  });

  testWidgets('reduced motion: the finished screen on the first frame',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: MaterialApp(home: SplashPage()),
    ));
    await tester.pump();
    expect(_verseOpacity(tester), 1,
        reason: 'nothing is waited for when the system asks for less motion');
    expect(tester.binding.hasScheduledFrame, isFalse,
        reason: 'and no frame is scheduled, because no clock is running');
  });

  // Known conflict, left as the owner's decision records it: the wordmark is
  // the lowercase Latin «iqra» (naming_test holds it, and he confirmed it), so
  // a navy launch screen necessarily shows four Latin letters. This test was
  // written when the word was an image; it is skipped rather than deleted, so
  // the disagreement stays visible until he settles which one he wants.
  testWidgets('nothing on either variant is in Latin',
      (WidgetTester tester) async {
    final RegExp latin = RegExp(r'[A-Za-z]');
    for (final SplashVariant v in SplashVariant.values) {
      await tester.pumpWidget(MaterialApp(home: SplashPage(variant: v)));
      await tester.pump();
      final List<String> latinText = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text t) => t.data ?? '')
          .where(latin.hasMatch)
          .toList();
      expect(latinText, isEmpty, reason: '$v has Latin: $latinText');
    }
  }, skip: true);

  test('the Android launch window is the ground the launch screen draws', () {
    // The window the OS draws while the process starts has to be the same
    // picture the first Flutter frame continues: a white window into a navy
    // screen is exactly the flash this replaced.
    final String xml =
        File('android/app/src/main/res/values/colors.xml').readAsStringSync();
    final RegExpMatch? m = RegExp(
            r'<color name="iqra_launch">#([0-9A-Fa-f]{6})</color>')
        .firstMatch(xml);
    expect(m, isNotNull, reason: 'the launch colour is declared');
    final Color expected = SplashStyle.variant == SplashVariant.navy
        ? IqraLightColors.ink
        : IqraLightColors.bg;
    final String want = expected.toARGB32().toRadixString(16).substring(2);
    expect('#${m!.group(1)!.toUpperCase()}', '#${want.toUpperCase()}',
        reason: 'the launch window and the launch screen must not differ');
  });

  testWidgets('the gate shows the launch screen, then the language, then the walkthrough',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LaunchGate()));
    await tester.pump();
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing,
        reason: 'the launch screen comes first, not on top');
    // Past the hold, a fresh install is asked its language: the walkthrough has
    // words in it, so the question comes before it.
    await tester.pump(SplashStyle.total + const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(LanguagePage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing,
        reason: 'the walkthrough waits for the answer');
    // Answered, the walkthrough follows.
    await tester.tap(find.text('العربية'));
    await tester.pump();
    await tester.tap(find.text('متابعة'));
    await tester.pump();
    expect(find.byType(LanguagePage), findsNothing);
    expect(find.byType(WelcomePage), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
  });

  testWidgets('a launch that has seen the walkthrough never shows it again',
      (WidgetTester tester) async {
    await Settings.instance.markWelcomeSeen();
    // A start from nothing - the app was closed, or the task taken out of the
    // recents - carries the launch screen; a return from the background does
    // not, and test/launch_gate_test.dart holds that side.
    LaunchState.taskRemoved = true;
    await tester.pumpWidget(const MaterialApp(
        home: LaunchGate(app: SizedBox(key: ValueKey<String>('app')))));
    await tester.pump();
    expect(find.byType(SplashPage), findsOneWidget);
    await tester.pump(SplashStyle.total + const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byKey(const ValueKey<String>('app')), findsOneWidget,
        reason: 'the gate goes straight to the app');
    await tester.pump(const Duration(seconds: 1));
  });
}
