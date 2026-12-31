// The ayah reminder: one verse, ten minutes after each prayer, five a day.
//
// It was built, scheduled on the same path as the adhan alarms, and carrying a
// real verse from the app's own mushaf - and it never fired, because the switch
// on the screen wrote `prayer_ayah_notify` while the scheduler read the older
// `daily_notify`. Two keys, one feature, and the reminder was silently left out
// of every schedule. These cases hold the payload that actually goes to the
// platform, so the two can never drift apart again without failing here.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/clock.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('app.iqra/notifications');
  List<dynamic>? captured;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await Content.instance.init();
    // Just after midnight, so every one of today's five windows is still ahead
    // and the count does not depend on when the suite runs.
    PrayerService.clock = () => DateTime(2026, 6, 1, 0, 5);
    PrayerService.instance.compute();
    captured = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'status':
          return <String, Object>{
            'notifications': true,
            'exact': true,
            'channelOff': false,
          };
        case 'armed':
          return <String, Object>{
            'stored': 0,
            'armed': 0,
            'held': 0,
            'next': 0,
          };
        case 'firedLog':
          return <dynamic>[];
        case 'schedule':
          final Map<dynamic, dynamic> args =
              call.arguments as Map<dynamic, dynamic>;
          captured = jsonDecode(args['items'] as String) as List<dynamic>;
          return <String, Object>{'registered': 1, 'failed': '[]'};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    PrayerService.clock = appNow;
  });

  List<Map<String, dynamic>> ayahItems() => <Map<String, dynamic>>[
        for (final dynamic e in captured ?? const <dynamic>[])
          if ((e as Map<dynamic, dynamic>)['mode'] == 'daily')
            e.cast<String, dynamic>(),
      ];

  test('the switch on puts one ayah ten minutes after every prayer', () async {
    await Settings.instance.setPrayerAyahNotify(true);
    await PrayerNotifications.instance.reschedule();

    final List<Map<String, dynamic>> ayah = ayahItems();
    expect(ayah.length, 5 * 30,
        reason: 'five prayers a day, thirty days ahead');

    // The first day, exactly: every prayer plus ten minutes, no more and no
    // less, and nothing missing.
    final Map<PrayerSlot, DateTime> times =
        PrayerService.instance.timesOn(DateTime(2026, 6, 1));
    final Set<int> want = <int>{
      for (final PrayerSlot slot in PrayerSlot.values)
        if (slot.isPrayer)
          times[slot]!.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
    };
    final Set<int> got = <int>{
      for (final Map<String, dynamic> a in ayah)
        if (DateTime.fromMillisecondsSinceEpoch(a['at'] as int).day == 1)
          a['at'] as int,
    };
    expect(got, want, reason: 'ten minutes after each prayer, all five');

    // And each one carries a verse, with the reference a tap needs.
    for (final Map<String, dynamic> a in ayah) {
      expect((a['surah'] as num?)?.toInt() ?? 0, greaterThan(0),
          reason: 'a verse to open');
      expect((a['ayah'] as num?)?.toInt() ?? 0, greaterThan(0));
      expect(a['body'] as String, isNotEmpty);
    }
  });

  test('the switch off writes nothing at all', () async {
    await Settings.instance.setPrayerAyahNotify(false);
    await PrayerNotifications.instance.reschedule();
    expect(ayahItems(), isEmpty,
        reason: 'no ayah alarm may be left to fire behind his back');
    // The prayer alarms are not affected by this switch: it is the verse's own.
    expect(
      <dynamic>[
        for (final dynamic e in captured ?? const <dynamic>[])
          if ((e as Map<dynamic, dynamic>)['mode'] != 'daily') e,
      ],
      isNotEmpty,
    );
  });
}
