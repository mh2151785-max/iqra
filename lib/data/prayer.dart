// Prayer times: computed on device with the adhan engine, for the saved
// location and the method that belongs to that location.
import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';

import '../core/settings.dart';
import 'params_doc.dart';
import '../core/clock.dart';

enum PrayerSlot { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerSlotAr on PrayerSlot {
  String get ar => const {
        PrayerSlot.fajr: 'الفجر',
        PrayerSlot.sunrise: 'الشروق',
        PrayerSlot.dhuhr: 'الظهر',
        PrayerSlot.asr: 'العصر',
        PrayerSlot.maghrib: 'المغرب',
        PrayerSlot.isha: 'العشاء',
      }[this]!;

  String get key => name;

  bool get isPrayer => this != PrayerSlot.sunrise;
}

/// The instant a prayer's window closes: the next boundary in the day's own
/// order. Fajr closes at sunrise, dhuhr at asr, asr at maghrib, maghrib at
/// isha, and isha at the next fajr - which this day's map does not hold, so
/// isha answers null and its window is treated as still running. Sunrise opens
/// no window of its own and answers dhuhr.
///
/// One function, because two screens used to answer this question differently:
/// the prayer table greyed a row an hour after its adhan while the home screen
/// still called that prayer the prayer of the verse.
DateTime? prayerWindowEnds(PrayerSlot slot, Map<PrayerSlot, DateTime> times) {
  final List<PrayerSlot> order = PrayerSlot.values;
  final int i = order.indexOf(slot);
  if (i < 0) return null;
  for (int j = i + 1; j < order.length; j++) {
    final DateTime? t = times[order[j]];
    if (t != null) return t;
  }
  return null;
}

/// Whether a prayer can no longer be prayed at [now]: its window is behind the
/// clock. Sunrise is not a prayer and never answers true.
bool prayerWindowClosed(
    PrayerSlot slot, Map<PrayerSlot, DateTime> times, DateTime now) {
  if (!slot.isPrayer) return false;
  final DateTime? ends = prayerWindowEnds(slot, times);
  return ends != null && !now.isBefore(ends);
}

class PrayerService extends ChangeNotifier {
  PrayerService._();
  static final PrayerService instance = PrayerService._();

  Timer? _ticker;
  DateTime _now = appNow();

  /// The app's single clock seam: every read of "now" in this service goes
  /// through it, so a harness can pin the moment and a golden stops depending
  /// on when it was rendered.
  static DateTime Function() clock = appNow;
  Map<PrayerSlot, DateTime> today = const {};
  Map<PrayerSlot, DateTime> tomorrow = const {};
  /// Yesterday's times, kept for one reason: between midnight and Fajr nothing
  /// has started today, so the card's arc had no "from" and drew as a plain
  /// circle (owner, 30 December). The night's window runs from yesterday's
  /// Isha to today's Fajr.
  Map<PrayerSlot, DateTime> yesterday = const {};
  String? error;

  /// The clock, read live on every call. A stored copy of the moment was the
  /// bug: the rows and the preview ring read a field the ticker refreshed on
  /// its own schedule, so they answered for a minute that had already passed
  /// while the card answered for now (29 December). One read, one source.
  DateTime get now => clock();

  /// Test hook: pins the clock so the window logic can be checked at a chosen
  /// minute without waiting for one.
  @visibleForTesting
  void debugSetNow(DateTime at) {
    // One seam, not two. Pinning only the field left compute() reading the
    // static clock, so a harness that pinned 25 December was handed 26
    // December's times and current() answered null for every prayer - the
    // tests were checking the calendar, not the app. Every other test in the
    // tree pins the static clock, so the field follows it rather than the
    // other way round.
    _now = at;
    clock = () => at;
  }

  void start() {
    compute();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = clock();
      // recompute at midnight, or when the day of the cached times no longer matches
      if (today.isEmpty || _now.day != today[PrayerSlot.fajr]?.day) compute();
      notifyListeners();
    });
  }

  void disposeTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  CalculationParameters _params(String method) {
    CalculationMethod m;
    switch (method) {
      case 'ummAlQura':
        m = CalculationMethod.umm_al_qura;
        break;
      case 'muslimWorldLeague':
        m = CalculationMethod.muslim_world_league;
        break;
      case 'karachi':
        m = CalculationMethod.karachi;
        break;
      case 'dubai':
        m = CalculationMethod.dubai;
        break;
      case 'qatar':
        m = CalculationMethod.qatar;
        break;
      case 'kuwait':
        m = CalculationMethod.kuwait;
        break;
      case 'turkey':
        m = CalculationMethod.turkey;
        break;
      case 'northAmerica':
        m = CalculationMethod.north_america;
        break;
      case 'egyptian':
      default:
        m = CalculationMethod.egyptian;
    }
    final CalculationParameters p = method == 'egyptian'
        ? ParamsService.instance.current.parameters
        : m.getParameters();
    // One shadow length, the majority position, which is what the Egyptian
    // authority publishes: the ESA sheet's Asr matches this exactly on every
    // date we hold (14:43 on 2026-12-25). Two shadows would put Cairo an hour
    // later and break the sheet. Do not change this to Madhab.hanafi.
    p.madhab = Madhab.shafi;
    // Dhuhr is late on purpose, and the lateness comes from the method, not
    // from us: the Egyptian parameters carry methodAdjustments.dhuhr = 1
    // minute, added before the engine rounds to the nearest minute. So Dhuhr
    // lands 1 to 2 minutes after the published sheet, and a minute late is
    // what we want - an adhan a minute before the zenith is not. See
    // test/esa_times_test.dart for the tolerances agreed with the user, and
    // do not "fix" this by trimming the adjustment.
    // No per-prayer minute offsets: the times come from the method, exactly.
    // A saved value from an older build is ignored, not applied.
    return p;
  }

  /// Prayer times for any day, with the same coordinates, method and
  /// per-prayer adjustments the screen shows. The notification scheduler uses
  /// this, so a scheduled alert can never disagree with the table on screen.
  Map<PrayerSlot, DateTime> timesOn(DateTime date) {
    final s = Settings.instance;
    final coords = Coordinates(s.lat, s.lng);
    final params = _params(s.method);
    final t = PrayerTimes(coords, DateComponents.from(date), params);
    return <PrayerSlot, DateTime>{
      PrayerSlot.fajr: t.fajr,
      PrayerSlot.sunrise: t.sunrise,
      PrayerSlot.dhuhr: t.dhuhr,
      PrayerSlot.asr: t.asr,
      PrayerSlot.maghrib: t.maghrib,
      PrayerSlot.isha: t.isha,
    };
  }

  void compute() {
    try {
      final s = Settings.instance;
      final coords = Coordinates(s.lat, s.lng);
      final params = _params(s.method);
      final todayDate = clock();
      final t = PrayerTimes(coords, DateComponents.from(todayDate), params);
      final tm = PrayerTimes(
          coords, DateComponents.from(todayDate.add(const Duration(days: 1))), params);
      final PrayerTimes ym = PrayerTimes(coords,
          DateComponents.from(todayDate.subtract(const Duration(days: 1))), params);
      yesterday = {
        PrayerSlot.fajr: ym.fajr,
        PrayerSlot.sunrise: ym.sunrise,
        PrayerSlot.dhuhr: ym.dhuhr,
        PrayerSlot.asr: ym.asr,
        PrayerSlot.maghrib: ym.maghrib,
        PrayerSlot.isha: ym.isha,
      };
      today = {
        PrayerSlot.fajr: t.fajr,
        PrayerSlot.sunrise: t.sunrise,
        PrayerSlot.dhuhr: t.dhuhr,
        PrayerSlot.asr: t.asr,
        PrayerSlot.maghrib: t.maghrib,
        PrayerSlot.isha: t.isha,
      };
      tomorrow = {
        PrayerSlot.fajr: tm.fajr,
        PrayerSlot.sunrise: tm.sunrise,
        PrayerSlot.dhuhr: tm.dhuhr,
        PrayerSlot.asr: tm.asr,
        PrayerSlot.maghrib: tm.maghrib,
        PrayerSlot.isha: tm.isha,
      };
      error = null;
    } catch (e) {
      error = e.toString();
      today = const {};
      tomorrow = const {};
      yesterday = const {};
    }
    notifyListeners();
  }

  /// The next prayer that has not started yet, rolling to tomorrow's Fajr.
  ({PrayerSlot slot, DateTime at, bool tomorrow}) next() {
    for (final slot in PrayerSlot.values) {
      if (slot == PrayerSlot.sunrise) continue;
      final at = today[slot];
      if (at != null && at.isAfter(now)) return (slot: slot, at: at, tomorrow: false);
    }
    final DateTime fajr = tomorrow[PrayerSlot.fajr]!;
    // After the last prayer the hero counts down to tomorrow's Fajr, and that
    // stored time can be behind the clock: a phone asleep over midnight, a time
    // zone that moved, a table computed before either. Handing that to the
    // screen is the «٠:٠٠ متبقية» he saw with hours still to go, so a Fajr that
    // has already passed is read as the next day's.
    final DateTime at =
        fajr.isAfter(now) ? fajr : fajr.add(const Duration(days: 1));
    return (slot: PrayerSlot.fajr, at: at, tomorrow: true);
  }

  /// The prayer whose window we are inside, or null before Fajr and again
  /// between sunrise and Dhuhr.
  ///
  /// Fajr ends at sunrise, so sunrise clears the marker rather than being
  /// skipped: skipping it left "الآن" sitting on الفجر at 06:51 when the sun
  /// had already risen at 06:48.
  /// How long «الآن» lasts after the adhan.
  ///
  /// A window is not a moment: Isha's adhan at 18:26 does not make the row
  /// «الآن» at 19:27. Fifteen minutes is the grace in which a person is still
  /// praying that prayer, and after it the row is over like every other ended
  /// row. One named constant, and it can never overrun the next prayer: if the
  /// next adhan falls inside the grace, the row ends there.
  static const Duration currentGrace = Duration(minutes: 15);

  PrayerSlot? current() {
    PrayerSlot? c;
    for (final slot in PrayerSlot.values) {
      final at = today[slot];
      if (at == null || at.isAfter(now)) break;
      if (slot == PrayerSlot.sunrise) {
        c = null;
        continue;
      }
      c = slot;
    }
    if (c == null) return null;
    final DateTime at = today[c]!;
    final DateTime ends = at.add(currentGrace);
    // Recomputed from the clock on every call, so a screen opened or resumed
    // after the grace sees the ended state without waiting for a tick.
    if (!now.isBefore(ends)) return null;
    return c;
  }

  /// The last slot that has begun, sunrise included. Used for the progress
  /// bar, whose "from" is a boundary and not a prayer.
  PrayerSlot? _lastStarted() {
    PrayerSlot? c;
    for (final slot in PrayerSlot.values) {
      final at = today[slot];
      if (at == null || at.isAfter(now)) break;
      c = slot;
    }
    return c;
  }

  Duration remaining() {
    final n = next();
    final d = n.at.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  /// 0..1 progress between the previous prayer and the next one.
  double progress() {
    final n = next();
    final c = _lastStarted();
    // Before Fajr nothing has started today; the window then began at
    // yesterday's Isha, so the arc measures the night instead of collapsing to
    // zero.
    final from = c != null ? today[c] : yesterday[PrayerSlot.isha];
    if (from == null) return 0;
    final total = n.at.difference(from).inSeconds;
    if (total <= 0) return 0;
    final done = now.difference(from).inSeconds;
    return (done / total).clamp(0.0, 1.0);
  }
}
