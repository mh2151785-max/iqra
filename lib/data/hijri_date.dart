// The Hijri date the app shows: Egypt's announced date when it has been told
// it, the calculated Umm al-Qura date otherwise, and it never pretends the
// second is the first.
//
// Dar al-Ifta publishes today's date and nothing more:
//   https://di107.dar-alifta.org/api/HijriDate?langID=1
// It is fetched at most once per calendar day, at launch, with a short timeout.
// A failure is silent: no error, no retry in the same launch, no change to
// anything the user sees except the small marker that says "calculated".
//
// What is stored is an anchor, not a string: the Hijri date the source named,
// the Gregorian day it was fetched on, the time, and the source. From that we
// know exactly one hard fact - which Gregorian day was day N of that Hijri
// month - and we count forward from it. The anchor covers its month only:
// when the count would leave it, the date falls back to calculated until a
// fresh fetch names the new month. A month that Egypt makes 30 days is handled
// by the same rule, because the fetch on that day comes back as day 30 of the
// old month and re-anchors it.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/strings.dart';

import 'hijri_table.dart';

const String kHijriSource = 'dar-alifta';
const String kHijriSourceUrl = 'https://di107.dar-alifta.org/api/HijriDate?langID=1';
const String _prefsKey = 'hijriAnchor';

/// How many days of a month an anchor can vouch for. A lunar month is 29 or 30
/// days; day 1 through 29 are certain from a single anchor, day 30 is only
/// certain if a fetch told us the month was still running.
const int _anchoredDays = 29;

/// A calendar day with no clock in it: UTC midnight for a local date. Every
/// day is exactly 24 hours, so day counts cannot be eaten by a clock change.
DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

const List<String> _monthsAr = <String>[
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];

const List<String> _monthsEn = <String>[
  'Muharram',
  'Safar',
  'Rabi al-Awwal',
  'Rabi al-Thani',
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qa'dah",
  'Dhu al-Hijjah',
];

/// The name of a hijri month in the app's language, 1-based.
///
/// One table with two columns, and one function over it, so the card, the date
/// line, the calendar's header and its foot line can never disagree about what
/// month it is - in either language. The English twelve used to live in the
/// formatter and the Arabic twelve here, so the home card read «Rajab» while
/// the calendar page two taps away read «رجب» in the same English app.
String hijriMonthName(int month) =>
    Tr.isEnglish ? _monthsEn[month - 1] : _monthsAr[month - 1];

class HijriAnchor {
  const HijriAnchor({
    required this.hYear,
    required this.hMonth,
    required this.hDay,
    required this.fetchedOn,
    required this.fetchedAt,
    required this.source,
  });
  final int hYear;
  final int hMonth; // 1..12
  final int hDay; // 1..30
  final DateTime fetchedOn; // the Gregorian day, date only
  final DateTime fetchedAt;
  final String source;

  /// The Gregorian day that was the first of the anchored Hijri month.
  ///
  /// Date arithmetic, not duration arithmetic. Egypt's clocks move twice a
  /// year, so one local day is 23 or 25 hours long; a `Duration(days: n)`
  /// subtraction on local time lands at 23:00 of the wrong day and every
  /// offset measured from it is a day short. On UTC every day is 24 hours.
  DateTime get monthStart => _utcDay(fetchedOn).subtract(Duration(days: hDay - 1));

  int get daysSinceStart => _utcDay(fetchedOn).difference(monthStart).inDays;

  Map<String, Object> toJson() => <String, Object>{
        'hy': hYear,
        'hm': hMonth,
        'hd': hDay,
        'on': _ymd(fetchedOn),
        'at': fetchedAt.toIso8601String(),
        'src': source,
      };

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static HijriAnchor? fromJson(Map<String, dynamic> m) {
    final int? hy = (m['hy'] as num?)?.toInt();
    final int? hm = (m['hm'] as num?)?.toInt();
    final int? hd = (m['hd'] as num?)?.toInt();
    final DateTime? on = DateTime.tryParse('${m['on']}');
    final DateTime? at = DateTime.tryParse('${m['at']}');
    if (hy == null || hm == null || hd == null || on == null || at == null) return null;
    return HijriAnchor(
      hYear: hy,
      hMonth: hm,
      hDay: hd,
      fetchedOn: DateTime(on.year, on.month, on.day),
      fetchedAt: at,
      source: '${m['src'] ?? kHijriSource}',
    );
  }
}

/// One Hijri date, with whether it rests on an announcement.
class HijriDate {
  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
    required this.anchored,
    this.status = HijriStatus.table,
  });
  final int year;
  final int month;
  final int day;
  final bool anchored;

  /// How well this date is known: announced, calculated, projected, or the
  /// Umm al-Qura fallback. The calendar draws a projected holiday differently
  /// from an announced one, which is the only reason the field exists.
  final HijriStatus status;

  String get monthName => hijriMonthName(month);
}

/// What the app knows about the authority's announcement, kept separate from
/// what it merely hopes. The home line may only claim the first two.
enum HijriOutcome {
  /// No attempt has been made (or one is still pending): say nothing about
  /// the authority either way.
  none,

  /// We tried and could not reach the source. The app may say that and
  /// nothing more.
  unreachable,

  /// We reached the source and it named a month older than today. Only in
  /// this state may the app say the month has not been announced.
  reachedNoAnnouncement,

  /// We reached the source and it gave the date this app is showing.
  reached,
}

class HijriService extends ChangeNotifier {
  HijriService._();
  static final HijriService instance = HijriService._();

  HijriAnchor? anchor;

  /// Set by [refreshIfStale]; read by the home header to choose its sentence.
  HijriOutcome outcome = HijriOutcome.none;

  /// Whether an announcement contradicts the bundled table for the same day.
  /// The anchor still wins for its month; this only decides whether the app
  /// records that the two disagree, so it can be inspected.
  static bool contradicts(HijriDate mine, HijriTableEntry? row) =>
      row != null &&
      (row.year != mine.year || row.month != mine.month || row.day != mine.day);

  /// True when the last announcement disagreed with the bundled Egyptian table
  /// for the day it named. The anchor still wins for its month; this is the
  /// value to log or inspect to prove the announcement took.
  bool tableDisagrees = false;

  /// The two dates side by side when they disagree, empty otherwise.
  String tableNote = '';
  DateTime Function() clock = DateTime.now;

  /// Injected by tests.
  Future<http.Response> Function(Uri url)? fetchOverride;
  Duration timeout = const Duration(seconds: 6);
  bool _fetchedThisLaunch = false;

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> init() async {
    _fetchedThisLaunch = false;
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? raw = p.getString(_prefsKey);
    if (raw != null) {
      try {
        anchor = HijriAnchor.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        anchor = null;
      }
    }
  }

  /// Fetches at most once per calendar day and at most once per launch.
  /// Any failure leaves the anchor as it was.
  Future<void> refreshIfStale() async {
    if (_fetchedThisLaunch) return;
    _fetchedThisLaunch = true;
    final DateTime now = clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (anchor != null && _ymd(anchor!.fetchedOn) == _ymd(today)) {
      outcome = HijriOutcome.reached;
      return;
    }
    try {
      final Future<http.Response> call = fetchOverride != null
          ? fetchOverride!(Uri.parse(kHijriSourceUrl))
          : http.get(Uri.parse(kHijriSourceUrl));
      final http.Response res = await call.timeout(timeout);
      if (res.statusCode != 200) {
        outcome = HijriOutcome.unreachable;
        return;
      }
      // Decode the bytes ourselves: package:http falls back to Latin-1 when
      // the response carries no charset, which would mangle the Arabic.
      final HijriAnchor? parsed = parseAnchor(
        utf8.decode(res.bodyBytes, allowMalformed: true),
        fetchedOn: today,
        fetchedAt: now,
      );
      if (parsed == null) {
        outcome = HijriOutcome.unreachable;
        return;
      }
      anchor = parsed;
      // Reached, but does the answer actually cover today? If the source named
      // an older month, the announcement for this month has not happened yet -
      // that is a different fact from failing to reach it, and only this one
      // lets the app say so.
      outcome = dateOf(now).anchored
          ? HijriOutcome.reached
          : HijriOutcome.reachedNoAnnouncement;
      // Did the announcement contradict the table the app shipped with? The
      // anchor wins for its month either way; this records the difference so it
      // can be inspected rather than trusted.
      final HijriTableEntry? row = HijriTable.instance.forDay(today);
      final HijriDate mine = dateOf(today);
      tableDisagrees = contradicts(mine, row);
      tableNote = row == null
          ? ''
          : 'anchor ${mine.year}-${mine.month}-${mine.day} '
              'table ${row.year}-${row.month}-${row.day}';
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_prefsKey, jsonEncode(parsed.toJson()));
      notifyListeners();
    } catch (e, st) {
      outcome = HijriOutcome.unreachable;
      // silent by design: the app opens exactly as it does without this
      if (const bool.fromEnvironment('HIJRI_DEBUG')) {
        // ignore: avoid_print
        print('hijri fetch failed: $e\n$st');
      }
    }
  }

  /// Reads the one quoted string the source returns, in whichever of the two
  /// numeral systems it arrives, with or without a weekday or the هـ suffix.
  static HijriAnchor? parseAnchor(
    String body, {
    required DateTime fetchedOn,
    required DateTime fetchedAt,
  }) {
    String text = body.trim();
    if (text.startsWith('"') && text.endsWith('"') && text.length > 1) {
      text = text.substring(1, text.length - 1);
    }
    text = _toLatinDigits(text);
    int? month;
    int monthIndex = -1;
    // The source answers in Arabic whatever language the app is in, so the
    // parser reads the Arabic names: this is what the API said, not what the
    // screen shows.
    for (int i = 0; i < _monthsAr.length; i++) {
      final int at = text.indexOf(_monthsAr[i]);
      if (at >= 0 && (monthIndex < 0 || at < monthIndex)) {
        month = i + 1;
        monthIndex = at;
      }
    }
    if (month == null) return null;
    final List<int> numbers = RegExp(r'\d+')
        .allMatches(text)
        .map((RegExpMatch m) => int.parse(m.group(0)!))
        .toList();
    if (numbers.length < 2) return null;
    // day before the month name, year after it
    int? day;
    int? year;
    for (final RegExpMatch m in RegExp(r'\d+').allMatches(text)) {
      final int v = int.parse(m.group(0)!);
      if (m.start < monthIndex) {
        day = v;
      } else if (year == null && m.start > monthIndex && v > 100) {
        year = v;
      }
    }
    if (day == null || year == null) return null;
    if (day < 1 || day > 30 || year < 1300 || year > 1600) return null;
    return HijriAnchor(
      hYear: year,
      hMonth: month,
      hDay: day,
      fetchedOn: DateTime(fetchedOn.year, fetchedOn.month, fetchedOn.day),
      fetchedAt: fetchedAt,
      source: kHijriSource,
    );
  }

  static String _toLatinDigits(String s) {
    final StringBuffer out = StringBuffer();
    for (final int rune in s.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        out.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        out.writeCharCode(0x30 + (rune - 0x06F0));
      } else {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }

  /// The Hijri date for a Gregorian day: anchored when the stored anchor
  /// covers that day, calculated otherwise.
  HijriDate dateOf(DateTime day) {
    final DateTime d = DateTime(day.year, day.month, day.day);
    final HijriAnchor? a = anchor;
    if (a != null) {
      final int offset = _utcDay(d).difference(a.monthStart).inDays;
      // An anchor vouches for days 1..29 of its month, and for day 30 when the
      // announcement itself was day 30 - that is the month Egypt made 30 days.
      final int covered = a.hDay > _anchoredDays ? a.hDay : _anchoredDays;
      if (offset >= 0 && offset < covered) {
        return HijriDate(
          year: a.hYear,
          month: a.hMonth,
          day: offset + 1,
          anchored: true,
        );
      }
      // An announcement that names day 30 has told us the month ran 30 days, so
      // the anchor also knows when the next month began. Without this the next
      // day goes back to the table, which believes the month was 29 days long,
      // and the app skips the first day of the following month: Egypt observed
      // 1 Rabi al-Thani on 13 September 2026 and the app drew 2 Rabi al-Thani.
      if (a.hDay > _anchoredDays && offset >= covered) {
        final int day = offset - covered + 1;
        int month = a.hMonth + 1;
        int year = a.hYear;
        if (month > 12) {
          month = 1;
          year += 1;
        }
        if (day <= _anchoredDays) {
          return HijriDate(
            year: year,
            month: month,
            day: day,
            anchored: true,
            status: HijriStatus.announced,
          );
        }
      }
    }
    // The bundled Egyptian table, when it covers this day: one source for the
    // header, the calendar cells and the holiday marks.
    final HijriTableEntry? row = HijriTable.instance.forDay(d);
    if (row != null) {
      return HijriDate(
        year: row.year,
        month: row.month,
        day: row.day,
        anchored: false,
        status: row.status,
      );
    }
    final HijriCalendar h = HijriCalendar.fromDate(d);
    return HijriDate(
      year: h.hYear,
      month: h.hMonth,
      day: h.hDay,
      anchored: false,
      status: HijriStatus.table,
    );
  }

  HijriDate today() => dateOf(clock());
}
