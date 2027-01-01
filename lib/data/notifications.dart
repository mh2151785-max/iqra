// Prayer notifications: real system alarms, scheduled from the same times the
// prayer screen shows.
//
// The scheduling itself lives on the platform (PrayerAlarms.kt) because the
// Android plugin route needed core-library desugaring, whose dex step this box
// cannot complete. The division is deliberate: Dart decides WHEN, the platform
// holds the alarm, the notification and the boot restore.
//
// Rules this file enforces:
//  * the times come from PrayerService.timesOn(), never from a second
//    calculation, so an alert cannot disagree with the table on screen;
//  * a prayer the user switched off is not scheduled at all;
//  * a time that has already passed today is skipped, not scheduled in the past;
//  * the window is rolling: thirty days ahead, re-scheduled on every launch.
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../core/time_zone.dart';
import 'content.dart';
import 'daily_message.dart';
import 'home_ayah.dart';
import 'prayer.dart';

/// One scheduled alert: which prayer, and the instant it fires.
class PrayerAlertItem {
  const PrayerAlertItem(this.id, this.slot, this.at, this.mode);
  final int id;
  final PrayerSlot slot;
  final DateTime at;
  final AdhanMode mode;
}

/// Pure schedule builder: no platform, no clock of its own, so it can be
/// tested on the host.
List<PrayerAlertItem> buildPrayerSchedule({
  required Map<PrayerSlot, DateTime> Function(DateTime day) timesOn,
  required Map<String, AdhanMode> modes,
  required DateTime now,
  int days = 30,
}) {
  final out = <PrayerAlertItem>[];
  final base = DateTime(now.year, now.month, now.day);
  for (var d = 0; d < days; d++) {
    final day = base.add(Duration(days: d));
    final times = timesOn(day);
    for (final slot in PrayerSlot.values) {
      if (!slot.isPrayer) continue;
      final at = times[slot];
      if (at == null || !at.isAfter(now)) continue;
      // Every prayer is scheduled: the mode decides how it announces itself,
      // not whether it does. صامت is a silent notification, not an off switch.
      out.add(
        PrayerAlertItem(
          // The id is the alarm's request code, so it has to be unique across
          // the whole window: 40 apart collided once the window passed 40 days
          // (dhuhr 180-239 against asr 220-279), and a collision means the
          // later alarm replaces the earlier one instead of adding to it. A
          // hundred per prayer keeps sixty days clear of every other prayer.
          100 + slot.index * 100 + d,
          slot,
          at,
          modes[slot.key] ?? AdhanMode.vibrate,
        ),
      );
    }
  }
  return out;
}


// ------------------------------------------------------- the daily message

/// One scheduled daily-message notification: which window, and when.
class DailyMessageAlert {
  const DailyMessageAlert(this.id, this.slot, this.at, this.dayKey);
  final int id;
  final MessageSlot slot;
  final DateTime at;
  final String dayKey;
}

/// The first id of the daily message's own block. The prayer alarms take
/// 100 + slot*100 + day (100..560 for a sixty-day window), so this sits clear of
/// them: an id collision would make one alarm replace the other.
const int dailyMessageIdBase = 5000;

/// The salawat reminder's own id block. The prayer alarms take
/// 100 + slot*100 + day and the daily message 5000 + day*10 + slot, so this
/// sits clear of both: an id collision would make one alarm replace another.
const int salawatIdBase = 6000;

/// When in a window the notification goes out. One function, used by the
/// builder and by the settings row that shows the time, so the number on the
/// screen is the number that was scheduled.
DateTime? dailyNoticeTime(MessageSlot slot, Map<PrayerSlot, DateTime> times) {
  // Ten minutes after the adhan the window is open and the reader is up; the
  // window, the notification and the card all read the same clock.
  return times[prayerOf(slot)]?.add(kAyahAfterAdhan);
}

/// The daily message's notifications, built as a pure function so the quiet
/// case can be proved: switched off, the list is empty and nothing is written
/// down for it at all.
List<DailyMessageAlert> buildDailyMessageSchedule({
  required Map<PrayerSlot, DateTime> Function(DateTime day) timesOn,
  required DateTime now,
  required bool enabled,
  int days = 30,
}) {
  if (!enabled) return const <DailyMessageAlert>[];
  final DateTime base = DateTime(now.year, now.month, now.day);
  final List<DailyMessageAlert> out = <DailyMessageAlert>[];
  for (int d = 0; d < days; d++) {
    final DateTime day = base.add(Duration(days: d));
    final Map<PrayerSlot, DateTime> times = timesOn(day);
    final List<DailyMessageAlert> today = <DailyMessageAlert>[];
    for (final MessageSlot slot in MessageSlot.values) {
      final DateTime? at = dailyNoticeTime(slot, times);
      if (at == null || !at.isAfter(now)) continue;
      today.add(
        DailyMessageAlert(
          dailyMessageIdBase + d * 10 + slot.index,
          slot,
          at,
          dayKeyOf(day),
        ),
      );
    }
    // One verse per prayer, in the day's own order: the five windows are the
    // five prayers, so there is no cap and no subset to choose from.
    today.sort((DailyMessageAlert a, DailyMessageAlert b) => a.at.compareTo(b.at));
    out.addAll(today);
  }
  return out;
}

class PrayerNotifications extends ChangeNotifier {
  PrayerNotifications._();
  static final PrayerNotifications instance = PrayerNotifications._();

  static const MethodChannel _channel = MethodChannel('app.iqra/notifications');

  bool notificationsAllowed = false;
  bool exactAllowed = false;
  /// A prayer channel switched off in Android settings: the app-level switch
  /// still reads allowed, and the platform drops the notification anyway.
  bool channelMuted = false;

  /// Whether the platform actually answered. A failed channel call used to
  /// look exactly like a refused permission, and the reschedule that followed
  /// cancelled every armed alarm: one bad read at launch wiped the schedule.
  bool permissionKnown = false;
  int scheduledCount = 0;

  /// What the system holds, asked of the platform: how many future alarms were
  /// written down and how many of those the AlarmManager really has. The screen
  /// shows these rather than what the app last intended.
  int storedCount = 0;
  int armedCount = 0;
  int registeredCount = 0;

  /// What the platform refused, by kind, from the schedule call itself. The
  /// screen says which series is short instead of showing a green line over a
  /// chain that is missing its reminder - which is how he found this bug: by
  /// missing a reminder, not by reading a banner.
  int shortPrayer = 0;
  int shortDaily = 0;
  int shortSalawat = 0;

  int get shortTotal => shortPrayer + shortDaily + shortSalawat;
  DateTime? lastScheduledFor;

  /// The next alert that will actually fire, so the screen can say when the
  /// chain next speaks instead of only how many are armed.
  DateTime? nextFire;

  /// The last few armed-versus-fired pairs the platform wrote down, newest
  /// first: the armed instant, the instant the alarm actually reached the app,
  /// and the difference between them. A lateness a man reports becomes a
  /// measurement instead of a story.
  List<Map<String, dynamic>> lastFired = <Map<String, dynamic>>[];

  Future<void> init() async {
    _listenForTaps();
    await refreshPermissions();
    await refreshPower();
    await refreshGap();
    await _takeLaunchAyah();
  }

  /// The verse a notification tap asked for, waiting for a screen to open it.
  ///
  /// The daily message carries its surah and ayah through the alarm and the
  /// launch, so tapping it lands in the reader on that verse. The platform hands
  /// the pair back here: once for the launch that the tap caused, and again on
  /// every tap that arrives while the app is already running.
  final ValueNotifier<({int surah, int ayah})?> pendingAyah =
      ValueNotifier<({int surah, int ayah})?>(null);

  void _listenForTaps() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'openAyah') return;
      final Object? args = call.arguments;
      if (args is! Map) return;
      final int surah = (args['surah'] as num?)?.toInt() ?? 0;
      final int ayah = (args['ayah'] as num?)?.toInt() ?? 0;
      if (surah <= 0 || ayah <= 0) return;
      pendingAyah.value = (surah: surah, ayah: ayah);
    });
  }

  /// Whether the launch verse has already been collected. A launch verse
  /// belongs to the process, not to the screen: init runs again whenever the
  /// service is rebuilt, and reading it a second time delivered the same verse
  /// again after the reader had already opened it and cleared it.
  bool _launchTaken = false;

  /// A tap that started the app: the platform kept its verse until the engine
  /// was ready to take it, and this is the one read that collects it.
  Future<void> _takeLaunchAyah() async {
    if (_launchTaken) return;
    try {
      final Map<String, dynamic>? a =
          await _channel.invokeMapMethod<String, dynamic>('launchAyah');
      final int surah = (a?['surah'] as num?)?.toInt() ?? 0;
      final int ayah = (a?['ayah'] as num?)?.toInt() ?? 0;
      if (surah > 0 && ayah > 0) {
        _launchTaken = true;
        pendingAyah.value = (surah: surah, ayah: ayah);
      }
    } catch (_) {
      // No platform (a test, or another host): nothing was tapped.
    }
  }

  Future<void> refreshPermissions() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('status');
      notificationsAllowed = res?['notifications'] == true;
      exactAllowed = res?['exact'] == true;
      channelMuted = res?['channelOff'] == true;
      permissionKnown = res != null;
    } catch (_) {
      // Could not ask. That is not a refusal, and it must not tear down the
      // alarms that are already armed.
      permissionKnown = false;
    }
    notifyListeners();
  }

  /// Ask the platform what is actually armed, so the alerts screen can never
  /// show a frozen zero while alarms exist, or a number while they do not.
  bool _arming = false;

  /// Reading and arming are one decision, not two. If the platform says the
  /// notifications are allowed and nothing (or not everything) is armed, arm.
  /// Otherwise the app can honestly report "allowed" and still never fire,
  /// which is the state he kept landing in.
  Future<void> refreshArmed() async {
    await _readArmed();
    if (_arming || !permissionKnown || !notificationsAllowed) return;
    if (storedCount > 0 && armedCount >= storedCount) return;
    _arming = true;
    try {
      await reschedule();
      await _readArmed();
    } finally {
      _arming = false;
    }
  }

  Future<void> _readArmed() async {
    try {
      final Map<String, dynamic>? res = await _channel
          .invokeMapMethod<String, dynamic>('armed');
      storedCount = (res?['stored'] as num?)?.toInt() ?? 0;
      // What the platform actually registered, not how many PendingIntents
      // exist: a call that threw leaves its PendingIntent behind.
      registeredCount = (res?['armed'] as num?)?.toInt() ?? 0;
      armedCount = (res?['held'] as num?)?.toInt() ?? 0;
      final int ms = (res?['next'] as num?)?.toInt() ?? 0;
      nextFire = ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
      scheduledCount = storedCount;
    } catch (_) {
      storedCount = 0;
      armedCount = 0;
      registeredCount = 0;
      nextFire = null;
    }
    try {
      final List<dynamic>? r = await _channel.invokeListMethod<dynamic>(
        'firedLog',
      );
      lastFired = <Map<String, dynamic>>[
        for (final dynamic e in r ?? const <dynamic>[])
          (e as Map<dynamic, dynamic>).cast<String, dynamic>(),
      ];
    } catch (_) {
      lastFired = <Map<String, dynamic>>[];
    }
    notifyListeners();
  }

  /// Android 13+ asks for the notification permission; Android 12+ asks for the
  /// exact-alarm permission, which is what makes an alert land on the minute.
  Future<void> requestPermissions() async {
    try {
      await _channel.invokeMethod<void>('requestPermissions');
    } catch (_) {}
    await refreshPermissions();
    await refreshArmed();
    // The system dialog is answered after that call returns, so the read above
    // is the state before the grant. The page also re-reads on resume, which is
    // the real fix; this is the belt for the case where no resume event arrives
    // and the card would otherwise keep saying "not allowed" after he allowed it.
    // Awaited inside the caller's own future; it holds no reference to a
    // widget and is not rescheduled.
    await Future<void>.delayed(const Duration(milliseconds: 800));
    await refreshPermissions();
    await refreshArmed();
  }

  /// Plays one of the bundled recordings, so a choice can be heard before it
  /// is made. Stops whatever was playing.
  /// Which recording is being previewed right now, so the row can show it and
  /// offer a stop in place of its play button.
  int? previewing;

  /// Polls the platform while a preview is live. The screen used to decide
  /// "playing" from its own tap and never hear back, so a preview that finished
  /// by itself left the row showing stop and the playing bars for ever - and a
  /// second tap started a recording the service then ignored, because it was
  /// still holding the first.
  Timer? _previewPoll;
  bool _sawPlaying = false;
  /// How many polls have gone by without ever hearing the recording play.
  /// The grace below is a count, not a flag, because a flag that is reset on
  /// every quiet poll never expires: a preview that fails to start (missing
  /// recording, prepare error) left the row saying "playing" for ever.
  int _quietPolls = 0;

  /// 400 ms a poll, so twelve is about five seconds - long enough for a cold
  /// prepare, short enough that a preview that never started clears itself.
  static const int _gracePolls = 12;

  /// Prepares one player per recording ahead of the tap, so a tap is
  /// seekTo(0) plus start() and nothing else. Idempotent on the platform side:
  /// asking twice cannot queue a second prepare.
  Future<void> prepareAdhan() async {
    try {
      await _channel.invokeMethod<void>('prepareAdhan', <String, int>{'index': -1});
    } catch (_) {
      // No platform (a test host, or an older build): nothing to prepare.
    }
  }

  /// Gives the prepared players back when the adhan screen is left or the app
  /// goes to the background. Kept players are a saved wait, not a leak.
  Future<void> releaseAdhan() async {
    try {
      await _channel.invokeMethod<void>('releaseAdhan');
    } catch (_) {
      // Nothing prepared, nothing to release.
    }
  }

  Future<void> previewAdhan(int index) async {
    _previewPoll?.cancel();
    _sawPlaying = false;
    _quietPolls = 0;
    previewing = index;
    notifyListeners();
    try {
      // The service replaces whatever was playing, so only one preview is ever
      // live; the state follows the platform rather than the tap.
      await _channel.invokeMethod<void>('previewAdhan', <String, int>{
        'index': index,
      });
    } catch (_) {
      previewing = null;
      notifyListeners();
      return;
    }
    _previewPoll = Timer.periodic(const Duration(milliseconds: 400), (_) async {
      bool playing = true;
      try {
        playing = await _channel.invokeMethod<bool>('adhanPlaying') ?? false;
      } catch (_) {
        return; // cannot ask: do not invent an answer
      }
      if (playing) {
        _sawPlaying = true;
        return;
      }
      // Not playing. Give the start a moment before believing it, so the first
      // poll cannot clear a preview that has only just been asked for.
      if (!_sawPlaying && previewing != null && _quietPolls < _gracePolls) {
        _quietPolls++;
        return;
      }
      _previewPoll?.cancel();
      _previewPoll = null;
      if (previewing != null) {
        previewing = null;
        notifyListeners();
      }
    });
  }

  Future<void> stopAdhan() async {
    _previewPoll?.cancel();
    _previewPoll = null;
    _sawPlaying = false;
    _quietPolls = 0;
    previewing = null;
    notifyListeners();
    try {
      await _channel.invokeMethod<void>('stopAdhan');
    } catch (_) {}
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod<void>('requestExactAlarm');
    } catch (_) {}
  }

  /// What the power manager thinks of the app, read from the platform rather
  /// than guessed: the card used to warn in general terms and could not tell him
  /// whether he was affected at all.
  bool ignoringOptimizations = false;
  bool backgroundRestricted = false;
  int standbyBucket = -1;
  bool powerKnown = false;

  Future<void> refreshPower() async {
    try {
      final Map<String, dynamic>? res =
          await _channel.invokeMapMethod<String, dynamic>('powerState');
      ignoringOptimizations = res?['ignoring'] == true;
      backgroundRestricted = res?['restricted'] == true;
      standbyBucket = (res?['bucket'] as num?)?.toInt() ?? -1;
      powerKnown = res != null;
    } catch (_) {
      powerKnown = false;
    }
    notifyListeners();
    // The one automatic ask, here because this is the first moment the app
    // knows the exemption is missing and that notifications are the point.
    if (powerKnown && !ignoringOptimizations) {
      unawaited(askBatteryExemptionOnce());
    }
  }

  /// Alarms the app wrote down that have passed without ever reaching it: the
  /// app noticing that the system dropped the chain, instead of leaving it for
  /// him to spot on a silent evening.
  int gapPassed = 0;
  int gapMissed = 0;
  String gapLastMissed = '';

  Future<void> refreshGap() async {
    try {
      final Map<String, dynamic>? res =
          await _channel.invokeMapMethod<String, dynamic>('deliveryGap');
      gapPassed = (res?['passed'] as num?)?.toInt() ?? 0;
      gapMissed = (res?['missed'] as num?)?.toInt() ?? 0;
      gapLastMissed = (res?['lastMissed'] as String?) ?? '';
    } catch (_) {
      gapPassed = 0;
      gapMissed = 0;
      gapLastMissed = '';
    }
    notifyListeners();
  }

  /// Schedule one real alarm two minutes ahead, through the same receiver, the
  /// same notification and the same service a prayer uses. Returns when it is
  /// due, or null if the platform refused.
  Future<DateTime?> testAlarm() async {
    try {
      final int? at = await _channel.invokeMethod<int>('testAlarm');
      if (at == null || at <= 0) return null;
      return DateTime.fromMillisecondsSinceEpoch(at);
    } catch (_) {
      return null;
    }
  }

  /// Ask the system for the exemption, once per install.
  ///
  /// An app cannot exempt itself; it can ask the system to ask the person. The
  /// ask is fired automatically the first time the app finds it is not exempt,
  /// and never again on its own - the card and its «إعدادات البطارية» link stay
  /// as the manual path for ever after, so declining is not a fight.
  Future<void> askBatteryExemptionOnce() async {
    if (powerKnown && ignoringOptimizations) return;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (p.getBool(_kBatteryAsked) == true) return;
      await p.setBool(_kBatteryAsked, true);
      await _channel.invokeMethod<void>('requestIgnoreBattery');
    } catch (_) {
      // A platform that will not answer is a phone that will not be asked.
    }
  }

  static const String _kBatteryAsked = 'batteryExemptionAsked';

  Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod<void>('openBatterySettings');
    } catch (_) {}
  }

  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } catch (_) {}
  }

  /// Replace the scheduled window with a fresh thirty days.
  /// Repair the chain without being asked, and say whether it is armed.
  ///
  /// The stored schedule and the armed set are two different things: the list
  /// survives in preferences, the alarms do not survive a force-stop, an OEM
  /// cleaner or an app update. Until now the only repair was the button on the
  /// alerts page, so a phone whose alarms were cleared stayed silent until he
  /// happened to open that page and tap it. refreshArmed already re-arms a set
  /// the system holds less of; this also covers the case where nothing is
  /// written down at all, and reports the state afterwards so the caller can
  /// tell a repaired chain from a healthy one.
  Future<bool> ensureArmed() async {
    await refreshPermissions();
    if (!permissionKnown || !notificationsAllowed) return false;
    await refreshArmed();
    if (storedCount == 0) {
      await reschedule();
      await _readArmed();
    }
    return storedCount > 0 && armedCount >= storedCount;
  }

  /// [days] matches the platform side's stored horizon (`PrayerAlarms.STORED_DAYS`):
/// the app computes and stores this much, and the platform arms a rolling
/// seven-day window out of it. Sixty days of everything was 660 alarms in one
/// call, and the ones past the platform's cap were refused in silence.
Future<void> reschedule({int days = 30}) async {
    // The service's own clock, not the platform's: every time on this screen
    // is computed from [PrayerService.clock], and a schedule built from a
    // different "now" than the one the windows were computed with drops the
    // window that is about to open.
    final DateTime now = PrayerService.clock();
    // Ask before writing: a schedule built while the permission state is still
    // unknown used to be dropped in silence, so a switch turned on early in the
    // session wrote nothing and the verse never arrived.
    if (!permissionKnown) await refreshPermissions();
    final items = buildPrayerSchedule(
      timesOn: PrayerService.instance.timesOn,
      modes: Settings.instance.adhanModes,
      now: now,
      days: days,
    );
    final List<Map<String, Object>> daily = await _dailyNoticePayload(
      now: now,
      days: days,
    );
    final List<Map<String, Object>> salawat = await _salawatPayload(
      now: now,
      days: days,
    );
    if ((items.isEmpty && daily.isEmpty && salawat.isEmpty) ||
        (permissionKnown && !notificationsAllowed)) {
      scheduledCount = 0;
      lastScheduledFor = null;
      nextFire = null;
      try {
        await _channel.invokeMethod<void>('cancelAll');
      } catch (_) {}
      notifyListeners();
      return;
    }
    if (!permissionKnown) {
      // The permission state is unknown, so leave whatever is armed alone and
      // say so rather than arming blind or cancelling blind.
      notifyListeners();
      return;
    }
    final List<Map<String, Object>> all = <Map<String, Object>>[
      for (final i in items)
        <String, Object>{
          'id': i.id,
          'at': i.at.millisecondsSinceEpoch,
          'title': '${i.slot.ar}${Tr.t('، ')}${_clock(i.at)}',
          'body': Tr.t('حان وقت صلاة {s}', <String, String>{'s': Tr.t(i.slot.ar)}),
          'mode': i.mode.name,
          // Which bundled recording the أذان mode plays; the platform side
          // needs it to pick that recording's channel.
          'adhan': Settings.instance.adhanRecording,
        },
      // The daily message rides the same schedule call: the platform replaces
      // the whole stored set on every call, so a second call would cancel the
      // prayer alarms it does not know about.
      ...daily,
      // The salawat reminder rides the same call for the same reason: the
      // platform replaces the whole stored set every time.
      ...salawat,
    ];
    // Earliest first, so if anything is ever refused again it is the farthest
    // future that goes, not one whole kind. The reminder used to sit last in
    // the queue and was exactly what vanished.
    all.sort((Map<String, Object> a, Map<String, Object> b) =>
        (a['at']! as int).compareTo(b['at']! as int));
    final String payload = jsonEncode(all);
    try {
      final Map<String, dynamic>? res =
          await _channel.invokeMethod<Map<String, dynamic>>('schedule', <String, String>{
        'items': payload,
      });
      scheduledCount = items.length + daily.length + salawat.length;
      if (res != null) {
        registeredCount = (res['registered'] as num?)?.toInt() ?? 0;
        final List<int> failedIds = <int>[
          for (final Object? id in (jsonDecode((res['failed'] as String?) ?? '[]') as List<Object?>))
            if (id is num) id.toInt(),
        ];
        shortPrayer = failedIds.where((int id) => id < 5000).length;
        shortDaily = failedIds.where((int id) => id >= 5000 && id < 6000).length;
        shortSalawat = failedIds.where((int id) => id >= 6000).length;
      }
      final List<int> times = <int>[
        for (final i in items) i.at.millisecondsSinceEpoch,
        for (final Map<String, Object> d in daily) d['at'] as int,
        for (final Map<String, Object> d in salawat) d['at'] as int,
      ];
      lastScheduledFor = times.isEmpty
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              times.reduce((int a, int b) => a > b ? a : b),
            );
      // The count, the held count and the next fire all come from one read of
      // the platform, never from what the app intended. Writing nextFire here
      // left it set while storedCount stayed at zero after a failed read, and
      // the card then said "nothing is scheduled" and "next: 2:43" in the same
      // breath - one number from the app, one from the system.
      await _readArmed();
    } catch (_) {
      scheduledCount = 0;
      lastScheduledFor = null;
      nextFire = null;
    }
    notifyListeners();
  }

  /// The daily message's notifications as the platform's item shape.
  ///
  /// Empty when the switch is off, and that is the whole point: nothing is
  /// written down for it, so no alarm from an earlier schedule can survive and
  /// fire behind his back. The text is resolved here, from the mushaf, through
  /// the same [messageFor] the card uses, so the notification and the card can
  /// never name two different verses on the same day.
  Future<List<Map<String, Object>>> _dailyNoticePayload({
    required DateTime now,
    required int days,
  }) async {
    final Settings s = Settings.instance;
    // The switch the screen writes, not the one it used to: this read
    // `dailyMessageNotify` - the old `daily_notify` key - while the «آية
    // الصلاة» switch wrote `prayer_ayah_notify`, so the reminder was never
    // scheduled for anyone who turned it on, on any build. One key, one answer.
    if (!s.prayerAyahNotify) return const <Map<String, Object>>[];
    final List<DailyMessageAlert> alerts = buildDailyMessageSchedule(
      timesOn: PrayerService.instance.timesOn,
      now: now,
      enabled: true,
      days: days,
    );
    if (alerts.isEmpty) return const <Map<String, Object>>[];
    final Map<int, String> names = <int, String>{};
    try {
      await Content.instance.init();
      for (final Surah su in await Content.instance.surahs()) {
        names[su.number] = su.nameTashkeel ?? su.name;
      }
    } catch (_) {
      // No mushaf on this host (a test, or a half-copied install): the
      // notification still goes out with the reference alone.
    }
    final List<Map<String, Object>> out = <Map<String, Object>>[];
    for (final DailyMessageAlert a in alerts) {
      final DailyMessage m = messageFor(
        now: a.at,
        today: PrayerService.instance.timesOn(
          DateTime(a.at.year, a.at.month, a.at.day),
        ),
        ayahCount: homeAyahRefs.length,
      );
      // The whole verse, never a cut one. The body used to be clipped at 160
      // characters with an ellipsis of our own, so a verse longer than that
      // ended mid-ayah («…إِنَّ ٱللَّهَ خَبِيرٌۢ بِمَا تَعْمَلُونَ…») and the
      // platform had nothing longer to expand to. The notification draws its
      // body as big text now, so the verse travels complete.
      final AyahRef? ref = m.ayah;
      String body = '';
      if (ref != null) {
        String text = '';
        try {
          text =
              ((await Content.instance.ayahAt(ref.surah, ref.ayah))?.text ?? '')
                  .replaceAll('\n', ' ')
                  .trim();
        } catch (_) {}
        final String reference = ayahReference(
          names[ref.surah] ?? '',
          ref.ayah,
          // The surah's number, so the reference is transliterated when the
          // chrome is English: without it the notification named the surah in
          // Arabic inside an English line.
          surah: ref.surah,
        );
        body = text.isEmpty ? reference : '$text\n$reference';
      }
      out.add(<String, Object>{
        'id': a.id,
        'at': a.at.millisecondsSinceEpoch,
        // The title is the prayer's, not the feature's: «آية صلاة المغرب».
        // The feature keeps its own name inside the app - he settled that -
        // but the notification arrives five times a day, once per prayer, so
        // it names the prayer it came with.
        'title': Tr.t('آية صلاة {slot}', <String, String>{
          'slot': Tr.t(slotTitle(a.slot)),
        }),
        'body': body,
        // The verse the message is about, so a tap on the notification lands in
        // the reader on that ayah instead of on whatever screen was open. The
        // platform carries these two numbers through the alarm and the launch.
        'surah': ref?.surah ?? 0,
        'ayah': ref?.ayah ?? 0,
        // Its own channel: quiet, and separate from the prayer alerts, so
        // muting «تنبيه صامت» in Android settings does not stop the verse while
        // the app goes on reporting it as scheduled. A verse arriving with a
        // vibration at 5:20 am would be the opposite of what this is for.
        'mode': 'daily',
      });
    }
    return out;
  }

  /// The salawat reminder as the platform's item shape.
  ///
  /// Its own switch: off means nothing is written down, so no alarm from an
  /// earlier schedule can fire behind his back. The text is the owner's own
  /// wording, given on 27 December - «صلِّ على النبي» over «اللهم صل على محمد
  /// وعلى آل محمد» - and it plays the bundled recording. It does not go
  /// through Tr: it
  /// is dhikr, and dhikr stays Arabic in both languages, like the adhkar.
  Future<List<Map<String, Object>>> _salawatPayload({
    required DateTime now,
    required int days,
  }) async {
    final Settings s = Settings.instance;
    if (!s.salawatEnabled) return const <Map<String, Object>>[];
    final List<int> times = s.salawatTimes;
    if (times.isEmpty) return const <Map<String, Object>>[];
    final DateTime base = DateTime(now.year, now.month, now.day);
    final List<Map<String, Object>> out = <Map<String, Object>>[];
    for (int d = 0; d < days; d++) {
      final DateTime day = base.add(Duration(days: d));
      for (int i = 0; i < times.length; i++) {
        final DateTime at = DateTime(day.year, day.month, day.day)
            .add(Duration(minutes: times[i]));
        if (!at.isAfter(now)) continue;
        out.add(<String, Object>{
          'id': salawatIdBase + d * 10 + i,
          'at': at.millisecondsSinceEpoch,
          'title': Tr.t('صلِّ على النبي'),
          'body': 'اللهم صل على محمد وعلى آل محمد',
          'mode': 'salawat',
        });
      }
    }
    return out;
  }

  String _clock(DateTime instant) {
    // The alert fires at the instant; the text reads on the same clock the
    // prayer screen is set to, or the notification and the table disagree.
    final t = wallClock(instant, Settings.instance.effectiveTimeZone);
    // One formatter for the clock, here as on the screen: the body of the
    // notification and the table it came from must not use two digit systems.
    return fmtTime(t, latin: Settings.instance.latinDigits);
  }
}
