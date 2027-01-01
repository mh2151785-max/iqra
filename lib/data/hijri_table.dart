// Egypt's own Hijri table, bundled with the app.
//
// Built from Dar al-Ifta's crescent statements and NRIAG's Astronomical Guide
// 1448, one row per day, with the status of each row kept:
//   announced        Egypt observed it and said so
//   calculated       NRIAG's own guide
//   pending_sighting the day the sighting was awaited
//   projection       no Egyptian source yet: Umm al-Qura, flagged as a guess
//
// The status is the point. It is what lets the calendar draw a projected
// holiday differently from an announced one instead of presenting both with the
// same confidence, and it is what the app can log when an announcement
// contradicts the table it shipped with.
//
// The table covers 1 August 2026 to 31 December 2027. Outside that range the
// app falls back to the Umm al-Qura table in the `hijri` package.
import 'package:flutter/services.dart' show rootBundle;

/// How well a Hijri date is known.
enum HijriStatus {
  announced,
  calculated,
  pendingSighting,
  projection,

  /// Not in the bundled table: the Umm al-Qura fallback.
  table,
}

class HijriTableEntry {
  const HijriTableEntry(this.year, this.month, this.day, this.status);
  final int year;
  final int month;
  final int day;
  final HijriStatus status;
}

class HijriTable {
  HijriTable._();
  static final HijriTable instance = HijriTable._();

  Map<String, HijriTableEntry> _byDay = <String, HijriTableEntry>{};
  bool _loaded = false;

  bool get loaded => _loaded;
  int get days => _byDay.length;

  Future<void> init() async {
    if (_loaded) return;
    final String csv =
        await rootBundle.loadString('assets/hijri/egypt-1448-1449.csv');
    _byDay = parse(csv);
    _loaded = true;
  }

  /// The row for [day], or null when the table does not cover it.
  HijriTableEntry? forDay(DateTime day) => _byDay[key(day)];

  static String key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Map<String, HijriTableEntry> parse(String csv) {
    final Map<String, HijriTableEntry> out = <String, HijriTableEntry>{};
    final List<String> lines = csv.split('\n');
    if (lines.length < 2) return out;
    final List<String> head = lines.first.split(',');
    final int iDate = head.indexOf('date');
    final int iDay = head.indexOf('hijri_day');
    final int iMonth = head.indexOf('hijri_month_num');
    final int iYear = head.indexOf('hijri_year');
    final int iStatus = head.indexOf('status');
    if (iDate < 0 || iDay < 0 || iMonth < 0 || iYear < 0 || iStatus < 0) {
      return out;
    }
    for (final String line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final List<String> f = line.split(',');
      if (f.length <= iStatus) continue;
      out[f[iDate].trim()] = HijriTableEntry(
        int.parse(f[iYear]),
        int.parse(f[iMonth]),
        int.parse(f[iDay]),
        switch (f[iStatus].trim()) {
          'announced' => HijriStatus.announced,
          'calculated' => HijriStatus.calculated,
          'pending_sighting' => HijriStatus.pendingSighting,
          'projection' => HijriStatus.projection,
          _ => HijriStatus.table,
        },
      );
    }
    return out;
  }
}
