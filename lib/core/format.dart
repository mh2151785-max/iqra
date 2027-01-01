// Arabic formatting helpers: numerals, times, durations, dates.
//
// The app is Arabic-Indic by default (٠١٢٣…), with a display preference for
// Latin digits. Every value that can change uses tabular figures at the widget
// level; this file only decides the glyphs.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/hijri_date.dart';
import 'settings.dart';
import 'strings.dart';
import 'time_zone.dart';

import 'package:flutter/services.dart';

const _arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

String ar(String input, {bool latin = false}) {
  // English never prints Arabic-Indic digits, whatever the digit preference
  // says: the numerals belong to the language the chrome is in, and a date or
  // a page number in the other script is what makes an English screen look
  // half-converted.
  if (latin || Tr.isEnglish) return input;
  final sb = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    final i = ch.codeUnitAt(0) - 48;
    sb.write(i >= 0 && i <= 9 ? _arDigits[i] : ch);
  }
  return sb.toString();
}

/// Latin digits to Arabic-Indic, digit for digit, and nothing else. The corpus
/// stores the adhkar entry numbers in Latin digits because the publisher's DOCX
/// does; the printed book sets them in Arabic-Indic, so the conversion happens
/// at render time and the stored text stays byte-identical. Idempotent, so it
/// is safe to apply to a string that already went through it.
String arabicDigits(String input) {
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    out.writeCharCode(rune >= 0x30 && rune <= 0x39 ? rune + 0x0630 : rune);
  }
  return out.toString();
}

/// Folds Arabic for search: harakat and tatweel dropped, alef forms unified,
/// alef maqsura as yeh, ta marbuta as heh. So «العفاسى» finds «العفاسي», and a
/// name typed without vowels still matches one stored with them.
String foldArabic(String input) {
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    final String ch = String.fromCharCode(rune);
    if (ch == '\u0640' ||
        (rune >= 0x064B && rune <= 0x0652) ||
        rune == 0x0670) {
      continue;
    }
    out.write(switch (ch) {
      'أ' || 'إ' || 'آ' || 'ٱ' => 'ا',
      'ى' => 'ي',
      'ة' => 'ه',
      'ؤ' => 'و',
      'ئ' => 'ي',
      _ => ch,
    });
  }
  return out.toString().trim();
}

/// ٥:٠١ م
String fmtTime(DateTime t, {bool latin = false}) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  // «ص» and «م» are the Arabic half of the clock. English says AM and PM, and
  // says it in the same place: after the time, never before it.
  final suffix = Tr.isEnglish
      ? (t.hour < 12 ? 'AM' : 'PM')
      : (t.hour < 12 ? 'ص' : 'م');
  return '${ar('$h:$m', latin: latin)} $suffix';
}

/// ١٩٫٥ — one decimal, both parts in the chosen digits. Written once here
/// because it was written twice by hand, and one of the two copies converted
/// the separator but not the digits.
String fmtDecimal(double value,
    {bool latin = false, int decimals = 1, bool keepZero = false}) {
  final int scale = decimals <= 0 ? 1 : math.pow(10, decimals).toInt();
  final int scaled = (value * scale).round();
  final int whole = scaled ~/ scale;
  final int part = (scaled % scale).abs();
  // `keepZero` prints the fraction even when it is zero, for the columns the
  // shipped screens print as «٢٠٫٠» rather than «٢٠».
  if (decimals <= 0 || (part == 0 && !keepZero)) return ar('$whole', latin: latin);
  final String frac = ar(part.toString().padLeft(decimals, '0'), latin: latin);
  // The separator belongs to the language, not to the digits: English reads
  // «19.5» and Arabic «١٩٫٥». The Latin-digits preference is about the
  // numerals only, so a Latin-digit Arabic line still takes the Arabic
  // separator.
  final String sep = Tr.isEnglish ? '.' : '\u066B';
  return '${ar('$whole', latin: latin)}$sep$frac';
}

/// ٢٤ ديسمبر ٢٠٢٦ — an ISO date from a record, in the app's digits. An empty
/// or malformed value prints as «—» rather than as a guess.
const List<String> _arMonths = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// [latin] prints the month as its number and the digits in Latin - the short
/// technical form. [latinDigits] keeps the Arabic month name and prints only
/// the digits in Latin: that is the form a date takes when it describes the
/// app rather than scripture (a retrieval or verification date on the sources
/// page), and it is the same shape as the printed date above it, so one screen
/// never carries two date formats.
String fmtIsoDate(String iso, {bool latin = false, bool latinDigits = false}) {
  final List<String> p = iso.split('-');
  if (p.length != 3) return '—';
  final int? y = int.tryParse(p[0]);
  final int? m = int.tryParse(p[1]);
  final int? d = int.tryParse(p[2]);
  if (y == null || m == null || d == null || m < 1 || m > 12) return '—';
  final bool latinNums = latin || latinDigits;
  final String month = latin ? p[1] : _arMonths[m - 1];
  return '${ar('$d', latin: latinNums)} $month ${ar('$y', latin: latinNums)}';
}

/// ٢:٤٣:٠٧ — a clock time to the second, for a log line that has to be
/// exact. Same digits, same preference, same single source as [fmtTime].
String fmtClockSeconds(DateTime t, {bool latin = false}) {
  final String m = t.minute.toString().padLeft(2, '0');
  final String s = t.second.toString().padLeft(2, '0');
  return ar('${t.hour}:$m:$s', latin: latin);
}

/// ١:٢١ — remaining time as hours:minutes, or minutes when under an hour.
String fmtRemaining(Duration d, {bool latin = false}) {
  if (d.isNegative) d = Duration.zero;
  // Rounded to the nearest minute, not truncated. Truncating made the card lag
  // by up to a minute - 5 h 40 m 59 s printed as 5:40 for the whole minute -
  // and this number is read to answer one question: how long is left. With
  // rounding the worst error is thirty seconds, in either direction.
  final int totalMinutes = (d.inSeconds / 60).round();
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  // English does not read a colon between hours and minutes as a duration: it
  // reads as a clock time, so «4:56 remaining» says a quarter to five. The unit
  // is spelled, and the minutes-only case drops the empty hour instead of
  // printing «0:45».
  if (Tr.isEnglish) {
    // «8h 00m» is wider than the ring it is drawn in, and the two zeros say
    // nothing: an exact hour reads «8h». He saw the m touch the ring's stroke
    // on the installed build.
    if (h == 0) return '${ar('$m', latin: latin)}m';
    if (m == 0) return '${ar('$h', latin: latin)}h';
    return '${ar('$h', latin: latin)}h ${m.toString().padLeft(2, '0')}m';
  }
  if (h == 0) return ar('$m', latin: latin);
  return ar('$h:${m.toString().padLeft(2, '0')}', latin: latin);
}

/// Any short run that must keep its own left-to-right order inside an RTL
/// line: a number with its unit, a degree sign, a percentage, a speed. Without
/// the isolate the unit lands on the wrong side and the eye meets the last
/// digit first.
String ltrRun(String value) => '\u2066$value\u2069';

/// The misbaha's one line: the count, and the dhikr after it only when there is
/// one.
///
/// The separator used to be written unconditionally, so a person who chose
/// «بدون ذكر» read a line ending in a lone «·» - a mark promising a word that is
/// not there. The owner saw it on 27 December: «كارت التسبيح في الرئيسية
/// بيعرض «0 / 33 ·» بنقطة زيادة في الآخر».
String tasbihLine({required String count, String? dhikr}) {
  final String d = (dhikr ?? '').trim();
  return d.isEmpty ? count : '$count | $d';
}

/// A number and its degree sign, isolated as one left-to-right run.
/// Without the isolate the sign is placed on the left of the number in an RTL
/// line ("°١٣٦"), so the eye meets the last digit first and 136 reads as 61.
String degrees(int value, {bool latin = false}) =>
    ltrRun('${ar('$value', latin: latin)}°');

/// A prayer instant on the wall clock of the zone the app is set to, which is
/// the device's own zone unless the user pinned one.
/// A prayer's clock time, never printed before the instant it came from.
///
/// A computed entry can carry seconds: 5:15:40 printed as 5:15 tells a reader
/// the prayer has begun forty seconds before it has. So an entry time rounds
/// up to the next minute, and only a time that closes a window (sunrise) is
/// allowed to round down. At whole minutes, which is what the engine returns
/// today, both rules print the same thing.
String fmtTimeZoned(DateTime t, {bool latin = false, bool entry = true}) {
  final DateTime wall = wallClock(t, Settings.instance.effectiveTimeZone);
  final DateTime shown = entry && (wall.second > 0 || wall.millisecond > 0)
      ? wall.add(
          Duration(seconds: 60 - wall.second, milliseconds: -wall.millisecond),
        )
      : wall;
  return fmtTime(shown, latin: latin);
}

/// الخميس ١٦ رجب ١٤٤٨ هـ — from the date the service resolved, so an
/// announced date and a calculated one both print through here.
String fmtHijriDate(HijriDate d, DateTime gregorian, {bool latin = false}) {
  // The month comes from the one table in hijri_date.dart, which answers in the
  // app's language: this function used to hold the English twelve itself while
  // the calendar page read the Arabic twelve, so the same app named the same
  // month two ways on two screens.
  return '${weekdayAr(gregorian)} ${ar('${d.day}', latin: latin)} '
      '${d.monthName} ${ar('${d.year}', latin: latin)} '
      '${Tr.t('هـ')}';
}

const List<String> _monthsEn = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _monthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// يناير / January on its own: the calendar's header names the month without
/// the day, so it cannot go through fmtDayMonth.
String gregorianMonthName(int month) =>
    Tr.isEnglish ? _monthsEn[month - 1] : _monthsAr[month - 1];

/// الاثنين ٢٨ ديسمبر — the day and its month, without the year: a review date
/// is never a year away, and the year is noise in a row that is about the week.
String fmtWeekdayDayMonth(DateTime d, {bool latin = false}) =>
    '${weekdayAr(d)} ${ar('${d.day}', latin: latin)} '
    '${Tr.isEnglish ? _monthsEn[d.month - 1] : _monthsAr[d.month - 1]}';

/// ٢٤ ديسمبر — the day and its month. A memorised-on date is a date in the
/// last few months, and the year in it is noise: the log is not an archive.
String fmtDayMonth(DateTime d, {bool latin = false}) =>
    '${ar('${d.day}', latin: latin)} '
    '${Tr.isEnglish ? _monthsEn[d.month - 1] : _monthsAr[d.month - 1]}';

/// ٢٤ ديسمبر ٢٠٢٦
String fmtGregorian(DateTime d, {bool latin = false}) =>
    '${ar('${d.day}', latin: latin)} '
    '${Tr.isEnglish ? _monthsEn[d.month - 1] : _monthsAr[d.month - 1]} '
    '${ar('${d.year}', latin: latin)}';

/// ١:٣٥ — a position in a track, minutes and seconds. Minutes run past 60
/// rather than wrapping, because a long surah is one file.
String fmtPosition(Duration d, {bool latin = false}) {
  if (d.isNegative) d = Duration.zero;
  final int m = d.inMinutes;
  final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return ar('$m:$s', latin: latin);
}

String fmtClock(DateTime d, {bool latin = false}) => ar(
  '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
  latin: latin,
);

String weekdayAr(DateTime d) {
  const names = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  const english = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return (Tr.isEnglish ? english : names)[d.weekday - 1];
}

/// Tabular figures for any changing number, applied to a style.
TextStyle tabular(TextStyle s) =>
    s.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// The Arabic count word for a number of ayahs, and the phrase that carries it.
///
/// The grammar is the rule, not a string table to type by hand:
///   1        -> آية واحدة
///   2        -> آيتان
///   3 .. 10  -> N آيات
///   11 and up -> N آية
/// So Al-Fatiha reads "٧ آيات" and Al-Baqarah "٢٨٦ آية".
String ayahCountPhrase(int n, {bool latin = false}) {
  // English has no dual and no counted-noun agreement to carry: one, then
  // everything else plural.
  if (Tr.isEnglish) {
    if (n == 1) return 'one ayah';
    return '${ar(n.toString(), latin: latin)} ayahs';
  }
  if (n == 1) return 'آية واحدة';
  if (n == 2) return 'آيتان';
  final String digits = ar(n.toString(), latin: latin);
  if (n >= 3 && n <= 10) return '$digits آيات';
  return '$digits آية';
}

/// Pages, with the same count grammar:
///   1 -> صفحة, 2 -> صفحتان, 3..10 -> N صفحات, 11+ -> N صفحة
String pageCountPhrase(int n, {bool latin = false}) {
  final String unit = pageUnitPhrase(n);
  // Arabic's dual takes no digit: «صفحتان», not «٢ صفحتان».
  if (!Tr.isEnglish && n == 2) return unit;
  if (Tr.isEnglish && n == 1) return unit;
  return '${ar(n.toString(), latin: latin)} $unit';
}

/// The noun alone, in the count's own grammar, for the places where the number
/// is already drawn at display size beside it and printing it twice would read
/// as two different numbers: the khatma's «عليك اليوم» hero is «١٠» and
/// «صفحة», never «١٠» and «١٠ صفحة».
String pageUnitPhrase(int n) {
  if (Tr.isEnglish) return n == 1 ? 'page' : 'pages';
  if (n == 1) return 'صفحة';
  if (n == 2) return 'صفحتان';
  if (n >= 3 && n <= 10) return 'صفحات';
  return 'صفحة';
}

/// Days, with the count grammar:
///   1        -> يوم
///   2        -> يومان
///   3 .. 10  -> N أيام
///   11 and up -> N يومًا
String dayCountPhrase(int n, {bool latin = false}) {
  if (Tr.isEnglish) {
    if (n == 1) return 'one day';
    return '${ar(n.toString(), latin: latin)} days';
  }
  if (n == 1) return 'يوم';
  if (n == 2) return 'يومان';
  final String digits = ar(n.toString(), latin: latin);
  if (n >= 3 && n <= 10) return '$digits أيام';
  return '$digits يومًا';
}

/// Ranges of ayahs, with the same count grammar:
///   1 -> نطاق واحد, 2 -> نطاقان, 3..10 -> N نطاقات, 11+ -> N نطاقًا
String rangeCountPhrase(int n, {bool latin = false}) {
  if (Tr.isEnglish) {
    if (n == 1) return 'one range';
    return '${ar(n.toString(), latin: latin)} ranges';
  }
  if (n == 1) return 'نطاق واحد';
  if (n == 2) return 'نطاقان';
  final String digits = ar(n.toString(), latin: latin);
  if (n >= 3 && n <= 10) return '$digits نطاقات';
  return '$digits نطاقًا';
}

/// Typed numbers may arrive in either script. These two keep the field's text in
/// the app's own numerals while accepting a Latin keyboard, and read the value
/// back whichever way it was typed.
String toArabicDigits(String input) => ar(input);

int? parseEitherDigits(String input) {
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    final int i = rune - 0x30;
    if (i >= 0 && i <= 9) {
      out.write(i);
      continue;
    }
    final int arabic = rune - 0x0660;
    if (arabic >= 0 && arabic <= 9) {
      out.write(arabic);
      continue;
    }
    return null;
  }
  return int.tryParse(out.toString());
}

/// Keeps a numeric field in the digits of the language, whatever the keyboard
/// sends. Only digits get through.
///
/// It used to force Arabic-Indic digits always, which is why typing 8 into the
/// From verse field on an English screen showed ٨: the field was not translating
/// a word, it was rewriting his number in the other script. The digits belong to
/// the language like every other numeral in the app.
class ArabicDigitInputFormatter extends TextInputFormatter {
  const ArabicDigitInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final StringBuffer out = StringBuffer();
    // Where the caret ends up, counted in the text the person will see: every
    // character kept before the caret moves it one place. Dropping the caret
    // to the end on every keystroke is what makes a field fight the person
    // editing the middle of it.
    int caret = 0;
    final int oldCaret = newValue.selection.baseOffset;
    for (int i = 0; i < newValue.text.length; i++) {
      final int rune = newValue.text.codeUnitAt(i);
      final int latin = rune - 0x30;
      final int arabic = rune - 0x0660;
      final bool isDecimal = rune == 0x066B || rune == 0x2E || rune == 0x060C;
      // English keeps Latin digits; Arabic takes Arabic-Indic ones. A digit
      // typed in the other script is converted to the one on screen, so the
      // field always reads the way the rest of the app writes numbers.
      if (latin >= 0 && latin <= 9) {
        out.write(Tr.isEnglish ? '$latin' : _arDigits[latin]);
      } else if (arabic >= 0 && arabic <= 9) {
        out.write(Tr.isEnglish ? '$arabic' : _arDigits[arabic]);
      } else if (isDecimal) {
        // «٫» however it was typed, and only one of them: a field that needs
        // a decimal must not have it silently deleted, and one that does not
        // must not end up with «195» when the person typed «19.5».
        final String sep = Tr.isEnglish ? '.' : '\u066B';
        if (out.toString().contains(sep)) continue;
        out.write(sep);
      } else {
        continue;
      }
      if (i < oldCaret) caret++;
    }
    final String text = out.toString();
    final int offset = caret.clamp(0, text.length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
