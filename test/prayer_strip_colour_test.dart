// The home strip is the five prayers in five columns, at 14 sp, with no room
// for the table's «• الآن». It used to paint the next prayer with the brand
// accent and leave the current window as plain ink, so on the home screen all
// five columns read as one navy and the prayer you are inside could not be
// found at all - which is what he saw at 3x on the poster.
//
// It has three states now, and they are the palette's own marks rather than a
// local invention: inside the hour around the adhan the column is red, a
// prayer whose hour is behind him is grey, and the one he is waiting for is
// blue. The hour is the owner's, given on 27 December: red from one hour before
// the adhan to one hour after, grey after that, and red outranks blue. The
// clock is passed in, so each state can be held still here.
//
// This holds the strip to those tokens, and to a cue that is not colour: the
// rule under the name of the prayer whose window is open.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/widgets.dart';

void main() {
  setUpAll(() async {
    // fmtTimeZoned reads the display zone and the digit set from Settings.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    // The strip asks the app for its digit set now, not a global snapshot.
    Settings.instance.latinDigits = false;
    Settings.instance.language = 'ar';
  });

  final Map<String, DateTime> times = <String, DateTime>{
    'fajr': DateTime(2026, 12, 25, 5, 16),
    'dhuhr': DateTime(2026, 12, 25, 11, 56),
    'asr': DateTime(2026, 12, 25, 14, 43),
    'maghrib': DateTime(2026, 12, 25, 17, 2),
    'isha': DateTime(2026, 12, 25, 18, 25),
  };

  /// Pumps the strip at one moment and hands back a colour lookup for its times.
  Future<Color? Function(String)> pump(
    WidgetTester tester,
    ThemeData theme,
    DateTime now, {
    required String next,
    DateTime? nextAt,
  }) async {
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: PrayerStrip(
            times: times, next: next, nextAt: nextAt, now: now),
      ),
    ));
    final Iterable<Text> all = tester.widgetList<Text>(find.byType(Text));
    return (String text) {
      final Text t = all.firstWhere((Text w) => w.data == text);
      return t.style?.color;
    };
  }

  /// The short rule under the open window's name: 14 dp wide, 2 dp tall.
  int ruleCount(WidgetTester tester) => tester
      .widgetList<Container>(find.byType(Container))
      .where((Container c) =>
          c.decoration is BoxDecoration &&
          (c.decoration! as BoxDecoration).borderRadius != null &&
          c.constraints?.maxWidth == 14)
      .length;

  for (final (String name, IqraPalette palette, ThemeData theme)
      in <(String, IqraPalette, ThemeData)>[
    ('light', IqraPalette.light, IqraTheme.light()),
    ('dark', IqraPalette.dark, IqraTheme.dark()),
  ]) {
    testWidgets('$name: the strip carries the three prayer states',
        (WidgetTester tester) async {
      // 17:10 - maghrib at 17:02 is eight minutes behind him, so its window is
      // open; isha is 75 minutes out and is the prayer he waits for; fajr's
      // hour ended twelve hours ago.
      final Color? Function(String) at = await pump(
        tester,
        theme,
        DateTime(2026, 12, 25, 17, 10),
        next: 'isha',
      );

      expect(at('٥:٠٢ م'), palette.ink,
          reason: 'the open window\'s time is plain ink, marked by its rule');
      expect(at('٦:٢٥ م'), palette.nextMark,
          reason: 'the prayer coming carries nextMark');
      expect(at('٥:١٦ ص'), palette.prayerPast,
          reason: 'a prayer whose hour has closed is grey, not ink');
      expect(at('٥:٠٢ م'), isNot(palette.prayerNext),
          reason: 'the brand accent is not the prayer state');
      expect(at('١١:٥٦ ص'), palette.prayerPast,
          reason: 'dhuhr ended five hours ago');
      expect(ruleCount(tester), 1,
          reason: 'one rule, under the open window only');
      final Container rule = tester
          .widgetList<Container>(find.byType(Container))
          .firstWhere((Container c) =>
              c.decoration is BoxDecoration &&
              (c.decoration! as BoxDecoration).borderRadius != null &&
              c.constraints?.maxWidth == 14);
      expect((rule.decoration! as BoxDecoration).color, palette.currentMark,
          reason: 'the rule is the same mark as the time above it');
    });

    testWidgets('$name: the window opens before the adhan, and outranks next',
        (WidgetTester tester) async {
      // 18:05 - isha at 18:25 is twenty minutes away, inside the window, and it
      // is also the next prayer: the window's colour wins over the waiting one.
      // maghrib's window closed three minutes ago, at 18:02.
      final Color? Function(String) at = await pump(
        tester,
        theme,
        DateTime(2026, 12, 25, 18, 5),
        next: 'isha',
      );

      expect(at('٦:٢٥ م'), palette.nextMark,
          reason: 'the colour follows the prayer he waits for');
      expect(at('٥:٠٢ م'), palette.prayerPast,
          reason: 'maghrib is behind him now');
      expect(ruleCount(tester), 1,
          reason: 'the open window is still marked, by its rule');
    });

    testWidgets('$name: no window open, so no rule and no red',
        (WidgetTester tester) async {
      // 13:30 - asr's hour has not opened yet (it starts at 13:43) and dhuhr's
      // closed at 12:56: nothing is in a window, so the strip shows a waiting
      // prayer and four closed ones.
      final Color? Function(String) at = await pump(
        tester,
        theme,
        DateTime(2026, 12, 25, 13, 30),
        next: 'asr',
      );

      expect(at('٢:٤٣ م'), palette.nextMark,
          reason: 'asr is the prayer he waits for');
      expect(at('١١:٥٦ ص'), palette.prayerPast,
          reason: 'dhuhr is more than an hour behind him');
      expect(at('٥:١٦ ص'), palette.prayerPast);
      expect(ruleCount(tester), 0,
          reason: 'the rule marks an open window, and none is open');
    });

    testWidgets('$name: the hour after the adhan is still red',
        (WidgetTester tester) async {
      // 15:30 - asr was at 14:43, forty-seven minutes ago, so the hour he gave
      // is still open on the far side of the adhan; maghrib is 92 minutes out.
      final Color? Function(String) at = await pump(
        tester,
        theme,
        DateTime(2026, 12, 25, 15, 30),
        next: 'maghrib',
      );

      expect(at('٢:٤٣ م'), palette.ink,
          reason: 'the window runs an hour after the adhan too, and its time '
              'stays plain ink with the rule marking it');
      expect(at('٥:٠٢ م'), palette.nextMark,
          reason: 'maghrib is outside the hour, so it is blue');
      expect(ruleCount(tester), 1);
    });

    testWidgets('$name: after isha the next prayer is tomorrow fajr',
        (WidgetTester tester) async {
      // 21:00 on the 25th, and the prayer he waits for is fajr at 5:16 on the
      // 26th. Today's fajr is sixteen hours behind him, so the strip is told
      // the instant separately; without it the coming prayer was painted grey.
      final Color? Function(String) at = await pump(
        tester,
        theme,
        DateTime(2026, 12, 25, 21, 0),
        next: 'fajr',
        nextAt: DateTime(2026, 12, 26, 5, 16),
      );

      expect(at('٥:١٦ ص'), palette.nextMark,
          reason: 'tomorrow fajr is the prayer he waits for, so it is blue');
      expect(at('٦:٢٥ م'), palette.prayerPast,
          reason: 'isha was two and a half hours ago');
      expect(ruleCount(tester), 0,
          reason: 'none of the five is inside its hour');
    });
  }
}
