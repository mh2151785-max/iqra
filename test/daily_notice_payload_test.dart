// What the daily message hands the platform, and what a tap on it hands back.
//
// Two defects the owner found on his phone on 27 December: the notification cut
// the verse mid-ayah, and tapping it opened the app instead of the verse. The
// first was ours in two places - the body was clipped at 160 characters with an
// ellipsis, and the notification had no big-text style, so even the clipped text
// had nothing to expand to. This test reads the payload the platform is given,
// so a cut verse fails here rather than on his lock screen.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const MethodChannel channel = MethodChannel('app.iqra/notifications');
  final List<String> scheduled = <String>[];
  Map<String, Object> launchAyah = <String, Object>{};

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 26, 4, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 4, 0));
    PrayerService.instance.compute();
    // The switch the screen actually writes. This test used to turn on
    // `dailyMessageNotify`, the old key nothing read, which is why it stayed
    // green while the reminder was never scheduled in the app.
    await Settings.instance.setPrayerAyahNotify(true);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'schedule':
          final Map<dynamic, dynamic> args =
              call.arguments as Map<dynamic, dynamic>;
          scheduled.add(args['items'] as String);
          return null;
        case 'status':
          return <String, Object>{
            'notifications': true,
            'exact': true,
            'channelOff': false,
          };
        case 'armed':
          return <String, Object>{
            'stored': 0,
            'held': 0,
            'armed': true,
            'registered': 0,
            'next': 0,
            'fired': <Object>[],
          };
        case 'launchAyah':
          return launchAyah;
        default:
          return null;
      }
    });
  });

  List<Map<String, dynamic>> dailyItems() {
    expect(scheduled, isNotEmpty, reason: 'nothing was handed to the platform');
    final List<dynamic> all =
        jsonDecode(scheduled.last) as List<dynamic>;
    return <Map<String, dynamic>>[
      for (final dynamic e in all)
        if ((e as Map<String, dynamic>)['mode'] == 'daily') e,
    ];
  }

  test('the whole verse travels, never a cut one', () async {
    await PrayerNotifications.instance.reschedule(days: 2);
    final List<Map<String, dynamic>> daily = dailyItems();
    expect(daily, isNotEmpty, reason: 'the switch is on, so a verse is due');
    for (final Map<String, dynamic> d in daily) {
      final String body = d['body'] as String;
      expect(body.contains('…'), isFalse,
          reason: 'a body with an ellipsis is a verse we cut ourselves');
      final int surah = (d['surah'] as num).toInt();
      final int ayah = (d['ayah'] as num).toInt();
      expect(surah, greaterThan(0), reason: 'the verse must name its surah');
      expect(ayah, greaterThan(0), reason: 'the verse must name its ayah');
      final String full =
          (await Content.instance.ayahAt(surah, ayah))?.text.replaceAll('\n', ' ').trim() ?? '';
      expect(full, isNotEmpty);
      // The body is the verse, complete, then the reference under it.
      expect(body.startsWith(full), isTrue,
          reason: 'body "${body.substring(0, body.length.clamp(0, 40))}…" '
              'is not the start of $surah:$ayah');
    }
    // The verse he saw cut is longer than the old 160-character clip.
    final int longest = daily
        .map((Map<String, dynamic> d) => (d['body'] as String).length)
        .reduce((int a, int b) => a > b ? a : b);
    expect(longest, greaterThan(160),
        reason: 'a body at or under 160 characters cannot prove the clip is gone');
    // ignore: avoid_print
    print('DAILY items=${daily.length} longestBody=$longest '
        'first=${daily.first['surah']}:${daily.first['ayah']} '
        'firstBodyLength=${(daily.first['body'] as String).length}');
  });

  test('a tap that started the app is collected once', () async {
    launchAyah = <String, Object>{'surah': 59, 'ayah': 18};
    await PrayerNotifications.instance.init();
    expect(PrayerNotifications.instance.pendingAyah.value,
        (surah: 59, ayah: 18));
    // Taken by the screen that opened it, and not delivered again.
    PrayerNotifications.instance.pendingAyah.value = null;
    await PrayerNotifications.instance.init();
    expect(PrayerNotifications.instance.pendingAyah.value, isNull,
        reason: 'the launch verse is read once, not once per init');
  });

  test('a tap while the app is running arrives as an event', () async {
    await PrayerNotifications.instance.init();
    PrayerNotifications.instance.pendingAyah.value = null;
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'app.iqra/notifications',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('openAyah', <String, int>{'surah': 2, 'ayah': 255}),
      ),
      (ByteData? _) {},
    );
    expect(PrayerNotifications.instance.pendingAyah.value,
        (surah: 2, ayah: 255));
  });
}
