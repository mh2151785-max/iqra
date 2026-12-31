// The verse on the home card and the verse in the reminder are one verse.
//
// His words, 31 December: «متأكد كمان إن الكارت اللي في الرئيسية اللي بيغير الآية
// كل صلاة بعد الأذان بـ10 دقايق برضه بيغير، وبياخد منه في الإشعارات — والكلام ده
// كله مرتبطين بسيستم واحد». They are: both go through `messageFor`, both take the
// window from `slotFor`, and both use the same ten-minute opening. These cases
// hold that, so a change to one side cannot silently leave the other behind.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/clock.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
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

  test('the reminder carries the card\'s verse, for every prayer of the day',
      () async {
    await Settings.instance.setPrayerAyahNotify(true);
    await PrayerNotifications.instance.reschedule();
    final List<Map<String, dynamic>> ayah = <Map<String, dynamic>>[
      for (final dynamic e in captured ?? const <dynamic>[])
        if ((e as Map<dynamic, dynamic>)['mode'] == 'daily')
          e.cast<String, dynamic>(),
    ];
    expect(ayah, isNotEmpty, reason: 'the reminder is scheduled at all');

    int checked = 0;
    for (final Map<String, dynamic> item in ayah) {
      final DateTime at = DateTime.fromMillisecondsSinceEpoch(item['at'] as int);
      // The card, at the same instant, with the same times the app holds.
      final DailyMessage card = messageFor(
        now: at,
        today: PrayerService.instance.timesOn(DateTime(at.year, at.month, at.day)),
        ayahCount: homeAyahRefs.length,
      );
      expect(card.ayah.surah, (item['surah'] as num).toInt(),
          reason: 'same surah at $at');
      expect(card.ayah.ayah, (item['ayah'] as num).toInt(),
          reason: 'same ayah at $at');
      checked++;
    }
    expect(checked, 5 * 30, reason: 'every reminder was compared');
  });

  test('the card turns over at the same minute the reminder fires', () {
    final Map<PrayerSlot, DateTime> day =
        PrayerService.instance.timesOn(DateTime(2026, 6, 1));
    final DateTime dhuhr = day[PrayerSlot.dhuhr]!;

    final DailyMessage nineMinutes = messageFor(
      now: dhuhr.add(const Duration(minutes: 9)),
      today: day,
      ayahCount: homeAyahRefs.length,
    );
    final DailyMessage tenMinutes = messageFor(
      now: dhuhr.add(const Duration(minutes: 10)),
      today: day,
      ayahCount: homeAyahRefs.length,
    );

    expect(nineMinutes.slot, MessageSlot.fajr,
        reason: 'nine minutes after the adhan the card still shows Fajr');
    expect(tenMinutes.slot, MessageSlot.dhuhr,
        reason: 'ten minutes after it, Dhuhr - the moment the reminder fires');
    expect(
      <int>[nineMinutes.ayah.surah, nineMinutes.ayah.ayah],
      isNot(<int>[tenMinutes.ayah.surah, tenMinutes.ayah.ayah]),
      reason: 'and it is a different verse',
    );
    // And the reminder's own time for that window is that same instant.
    expect(dailyNoticeTime(MessageSlot.dhuhr, day),
        dhuhr.add(const Duration(minutes: 10)),
        reason: 'the reminder fires at the minute the card turns over');
  });
}
